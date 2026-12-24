// Compact host integration example. Protocol state machines and driver are
// the original v0.8.23 implementation, not reimplemented in this example.
#include <nds.h>
#include <dswifi9.h>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include "download_broadcast.hpp"
extern "C" {
extern const uint8_t gp_download_bundle[];
extern const uint32_t gp_download_bundle_size;
void Wifi_Update(void);
}
static gp::DownloadPayload payload;
static gp::DownloadBroadcast sender;
static uint32_t now=0, lastBeacon=0;
static uint32_t lastRetries=0,lastFailures=0;
static uint8_t snippet=0;
static bool started=false;
static uint32_t ticks(){
    uint16_t high,low,check;
    do {high=TIMER_DATA(1);low=TIMER_DATA(0);check=TIMER_DATA(1);}while(high!=check);
    return uint32_t(high)<<16|low;
}
static bool observe(int aid){
    alignas(2) uint8_t mac[6];
    if(!Wifi_MultiplayerClientGetMacFromAID(aid,mac))return false;
    if(sender.observe(unsigned(aid),mac))return true;
    Wifi_MultiplayerKickClientByAID(aid);return false;
}
static void onReply(Wifi_MPPacketType type,int aid,int base,int length){
    if(!started || type!=WIFI_MPTYPE_REPLY || !observe(aid))return;
    if(length==0){const uint8_t idle[2]={0,1};sender.input(aid,idle,2,now);return;}
    if(length<2 || length>36)return;
    uint8_t reply[36];Wifi_RxRawReadPacket(base,length,reply);
    size_t declared=size_t(reply[0])*2+2;
    if(declared<=32 && (size_t(length)==declared ||
        size_t(length)==((declared+3)&~size_t(3)) || size_t(length)==declared+4))
        sender.input(aid,reply,declared,now);
}
static bool send(void*,const uint8_t* data,size_t size,uint16_t mask,bool boot){
    return Wifi_DownloadPlayCmdTxFrameTo(data,size,mask,boot?0x0106:0x016a)>=0;
}
static void signalUpdate(uint32_t,void*){} // No reentrant Wifi_Update.
static void wake(){}
static void pauseForever(const char* error){
    std::printf("\n%s\n",error);
    while(true)cothread_yield_irq(IRQ_VBLANK);
}
int main(){
    consoleDemoInit();powerOff(POWER_3D_CORE|POWER_MATRIX);
    std::printf("Download Play demo host\n");
    std::printf("Left/Right: guest count\nA: start\n");
    unsigned target=1;
    while(true){
        scanKeys();
        if((keysDown()&KEY_LEFT) && target>1)--target;
        if((keysDown()&KEY_RIGHT) && target<7)++target;
        std::printf("\x1b[4;0HGuests: %u",target);
        if(keysDown()&KEY_A)break;
        cothread_yield_irq(IRQ_VBLANK);
    }
    if(payload.load(gp_download_bundle,gp_download_bundle_size)!=gp::DownloadPayload::Result::Ready)
        pauseForever("Missing/invalid bundle.");
    if(!Wifi_InitDefault(INIT_ONLY|WIFI_LOCAL_ONLY))pauseForever("WiFi init failed.");
    fifoSetValue32Handler(FIFO_DSWIFI,signalUpdate,nullptr);
    uint8_t mac[6];Wifi_GetData(WIFIGETDATA_MACADDRESS,6,mac);
    // Session identifier, not cryptographic authentication.
    std::srand(unsigned(std::time(nullptr)));
    uint32_t nonce=uint32_t(std::rand())^0x44504431u; if(!nonce)nonce=1;
    if(!payload.bind(mac,nonce))pauseForever("Guest binding failed.");
    Wifi_IdleMode();
    while(!Wifi_DownloadPlayIdleReady()){Wifi_Update();cothread_yield_irq(IRQ_VBLANK);}
    Wifi_MultiplayerFromClientSetPacketHandler(onReply);
    Wifi_MultiplayerDownloadReceiverMode(true);
    if(Wifi_MultiplayerHostMode(7,500,9)<0)pauseForever("Host setup failed.");
    while(!Wifi_MultiplayerHostReady()){Wifi_Update();cothread_yield_irq(IRQ_VBLANK);}
    Wifi_SetChannel(1);Wifi_MultiplayerAllowNewClients(true);
    TIMER_CR(0)=TIMER_CR(1)=0;TIMER_DATA(0)=TIMER_DATA(1)=0;
    TIMER_CR(1)=TIMER_ENABLE|TIMER_CASCADE;
    TIMER_CR(0)=TIMER_ENABLE|ClockDivider_1024;
    gp::TickAccumulator clock;
    sender.begin(payload.package(),0,target,nullptr,send);
    Wifi_DownloadPlayTxInfo tx{};Wifi_DownloadPlayGetTxInfo(&tx);
    lastRetries=tx.retries;lastFailures=tx.failed;
    started=true;
    uint32_t lastService=uint32_t(-2),lastUI=uint32_t(-100),lastInput=uint32_t(-16);
    lastBeacon=uint32_t(-100);
    // Timer3 is free ONLY in the pinned no-IP ARM9 configuration.
    timerStart(3,ClockDivider_64,TIMER_FREQ_64(1000),wake);
    while(true){
        now=uint32_t(clock.update(ticks())*1024000ULL/BUS_CLOCK);
        if(now-lastService>=2){
            lastService=now;Wifi_Update();Wifi_DownloadPlayGetTxInfo(&tx);
            sender.transportFeedback(now,tx.retries-lastRetries,tx.failed-lastFailures,uint16_t(tx.result>>16));
            lastRetries=tx.retries;lastFailures=tx.failed;
            if(now-lastBeacon>=100){
                uint8_t vendor[136];sender.beacon(vendor,"DP Demo",uint16_t(nonce),snippet);
                if(Wifi_DownloadPlayBeacon(vendor)>=0){lastBeacon=now;snippet=(snippet+1)%10;}
            }
            uint16_t mask=Wifi_MultiplayerGetClientMask();
            sender.associations(mask);
            for(unsigned aid=1;aid<=7;++aid)if(mask&(1u<<aid))observe(aid);
            sender.tick(now);sender.finishDeparted(now,Wifi_DownloadPlayTxDrained());
        }
        if(now-lastInput>=16){
            lastInput=now;scanKeys();
            if(keysDown()&KEY_B)break;
            if(keysDown()&KEY_A){if(sender.failed())sender.retry(now);else if(sender.collecting())sender.startWithConnected();}
        }
        if(now-lastUI>=100){
            lastUI=now;
            std::printf("\x1b[6;0H%d%%  %u/%u finished  \n",sender.progress(),sender.completed(),sender.target());
            std::printf("%-30.30s\n",sender.label());
            std::printf("A: retry/use connected\nB: cancel\n");
        }
        if(sender.full() && Wifi_DownloadPlayTxDrained())break;
        cothread_yield_irq(IRQ_TIMER3);
    }
    bool complete=sender.full();
    started=false;timerStop(3);irqDisable(IRQ_TIMER3);REG_IF=IRQ_TIMER3;
    Wifi_MultiplayerAllowNewClients(false);
    Wifi_MultiplayerDownloadReceiverMode(false);Wifi_IdleMode();
    while(!Wifi_DownloadPlayIdleReady()){Wifi_Update();cothread_yield_irq(IRQ_VBLANK);}
    sender.cancel();payload.reset();Wifi_DisableWifi();
    while(!Wifi_Deinit()){Wifi_Update();cothread_yield_irq(IRQ_VBLANK);}
    pauseForever(complete?"Guests delivered.":"Cancelled.");
}
