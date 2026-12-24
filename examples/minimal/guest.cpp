// Original minimal homebrew guest for the Developer Kit.
// No filesystem, overlays, or embedded Download Play resource.
#include <nds.h>
#include <cstdio>
#include "download_play.hpp"
static volatile const uint8_t bootRecord[32] __attribute__((used))={
    'G','P','D','S','B','T','0','4',0,0,0,0,
    uint8_t(gp::DOWNLOAD_BUILD),uint8_t(gp::DOWNLOAD_BUILD>>8),
    uint8_t(gp::DOWNLOAD_BUILD>>16),uint8_t(gp::DOWNLOAD_BUILD>>24),
    0,0,0,0,0,0,1,3,0,0,0,0,0,0,0,0
};
int main(){
    consoleDemoInit();
    uint8_t record[32];
    for(unsigned i=0;i<sizeof(record);++i)record[i]=bootRecord[i];
    const auto boot=gp::decodeGuestBoot(record);
    std::printf("Custom Download Play guest\n\n");
    std::printf("This is our own ARM9 code.\n");
    if(boot.valid){
        std::printf("Host MAC: %02x:%02x:%02x:%02x:%02x:%02x\n",
                boot.mac[0],boot.mac[1],boot.mac[2],boot.mac[3],boot.mac[4],boot.mac[5]);
        std::printf("Room: %08lx\n",(unsigned long)boot.nonce);
        std::printf("Build: %08lx\n",(unsigned long)boot.build);
        std::printf("Channel: %u\n",boot.channel);
    }else std::printf("Unbound (standalone guest).\n");
    std::printf("\nReplace this main() with your\ncustom program.\n");
    while(true)cothread_yield_irq(IRQ_VBLANK);
}
