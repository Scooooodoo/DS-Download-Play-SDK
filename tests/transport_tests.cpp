#include "transport.hpp"
#include <array>
#include <cassert>
#include <cstdio>
#include <deque>
#include <random>
#include <vector>
using namespace gp;
struct Network {
    struct Frame { int from,to;std::vector<uint8_t> bytes; };
    struct Node { Network* net;int id;Transport transport;std::vector<uint8_t> received;int deliveries=0; };
    std::array<Node,8> nodes{};
    std::deque<Frame> frames;
    std::mt19937 rng{12};
    static bool send(void* ctx,int peer,const uint8_t* data,size_t n){
        auto& node=*static_cast<Node*>(ctx);auto& net=*node.net;
        if(net.rng()%13==0)return false;
        if(net.rng()%7==0)return true;
        Frame f{node.id,peer,{data,data+n}};
        if(net.rng()%19==0)f.bytes.back()^=1;
        if(net.rng()%11==0)net.frames.push_back(f);
        net.frames.push_back(std::move(f));return true;
    }
    static void receive(void* ctx,int peer,const uint8_t* data,size_t n){
        auto& node=*static_cast<Node*>(ctx);
        assert(peer>=0 && peer<8);node.received.assign(data,data+n);++node.deliveries;
    }
    Network(){
        for(int i=0;i<8;++i){
            nodes[i].net=this;nodes[i].id=i;
            nodes[i].transport.setCallbacks(&nodes[i],send,receive);
            nodes[i].transport.setSession(42);
        }
    }
    void tick(uint32_t now){
        for(auto& n:nodes)n.transport.tick(now);
        const auto count=frames.size();
        for(size_t i=0;i<count;++i){
            auto f=std::move(frames.front());frames.pop_front();
            nodes[f.to].transport.input(f.from,f.bytes.data(),f.bytes.size(),now);
        }
    }
};
int main(){
    Network net;
    std::vector<uint8_t> data(OBJECT_BYTES);
    for(size_t i=0;i<data.size();++i)data[i]=uint8_t(i*31+i/251);
    for(int i=1;i<8;++i)assert(net.nodes[0].transport.queue(i,data.data(),data.size(),1));
    uint32_t now=1;
    for(;now<120000;now+=17){
        net.tick(now);bool finished=true;
        for(int i=1;i<8;++i)finished&=!net.nodes[0].transport.busy(i)&&net.nodes[i].deliveries==1;
        if(finished)break;
    }
    assert(now<120000);
    for(int i=1;i<8;++i){
        assert(net.nodes[i].received==data && net.nodes[i].deliveries==1);
        assert(net.nodes[i].transport.queue(0,data.data(),data.size(),now));
    }
    for(;now<240000;now+=17){
        net.tick(now);bool finished=net.nodes[0].deliveries==7;
        for(int i=1;i<8;++i)finished&=!net.nodes[i].transport.busy(0);
        if(finished)break;
    }
    assert(now<240000 && net.nodes[0].received==data && net.nodes[0].deliveries==7);
    std::puts("PASS reliable SDK transport, eight endpoints, maximum objects, loss, duplicate, corruption and backpressure");
}
