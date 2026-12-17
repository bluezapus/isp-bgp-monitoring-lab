# 2026-12-14 12:09:56 by RouterOS 7.25
# system id = CHePZ7An2IF
#
/ip firewall address-list
add address=3.3.3.3 list=bgp-net
add address=192.168.20.0/24 list=bgp-net
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
/ip address
add address=192.168.100.3/24 interface=ether1 network=192.168.100.0
add address=10.0.13.2/30 interface=ether2 network=10.0.13.0
add address=10.0.23.2/30 interface=ether3 network=10.0.23.0
add address=192.168.20.1/24 interface=ether4 network=192.168.20.0
add address=3.3.3.3 interface=lo network=3.3.3.3
/ip dhcp-client
add interface=ether1 name=client1
/routing bgp instance
add as=65002 name=bgp1 router-id=3.3.3.3
/routing bgp connection
add instance=bgp1 local.role=ebgp name=to-R1 output.network=bgp-net \
    remote.address=10.0.13.1 .as=65001
add instance=bgp1 local.role=ibgp name=to-R2 nexthop-choice=force-self \
    output.network=bgp-net remote.address=10.0.23.1 .as=65002
/snmp
set enabled=yes
/system identity
set name=R3
