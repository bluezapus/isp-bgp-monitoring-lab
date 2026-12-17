# 2026-12-14 12:08:47 by RouterOS 7.25
# system id = BxiPFG0AqXI
#
/ip firewall address-list
add address=2.2.2.2 list=bgp-net
add address=192.168.10.0/24 list=bgp-net
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
/ip address
add address=192.168.100.2/24 interface=ether1 network=192.168.100.0
add address=10.0.12.2/30 interface=ether2 network=10.0.12.0
add address=10.0.23.1/30 interface=ether3 network=10.0.23.0
add address=2.2.2.2 interface=lo network=2.2.2.2
add address=192.168.10.1/24 interface=ether4 network=192.168.10.0
/ip dhcp-client
add interface=ether1 name=client1
/routing bgp instance
add as=65002 name=bgp1 router-id=2.2.2.2
/routing bgp connection
add instance=bgp1 local.role=ebgp name=to-R1 output.network=bgp-net \
    remote.address=10.0.12.1 .as=65001
add instance=bgp1 local.role=ibgp name=to-R3 nexthop-choice=force-self \
    output.network=bgp-net remote.address=10.0.23.2 .as=65002
add disabled=yes instance=bgp1 local.role=ibgp name=to-R3 remote.address=\
    10.23.0.2/32 .as=65002
/snmp
set enabled=yes
/system identity
set name=R2
