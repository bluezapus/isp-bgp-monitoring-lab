# ISP Network Monitoring (BGP) in GNS3

A GNS3 lab that simulates eBGP/iBGP between an ISP router and a customer network, with peer, interface, and routing monitoring and alerting in Zabbix.

## Overview

- Three routers running eBGP and iBGP (VyOS and MikroTik CHR).
- A dedicated out-of-band management network, separate from the BGP data path.
- Zabbix polls the devices over SNMP and raises an alert when a BGP peer goes down.
- Failover can be tested by shutting down one of the BGP sessions.

## Topology

![Topology](image.png)
## Components

|Node|Software|Role|
|---|---|---|
|R1|VyOS|ISP router|
|R2, R3|MikroTik CHR (RouterOS v7)|Customer routers|
|SW-MGMT|Cisco c3725 with NM-16ESW|Management switch|
|Zabbix|Zabbix 7.0 LTS on Debian (VirtualBox)|Monitoring server|
|PC1, PC2|VPCS|Clients|

## IP Addressing

|Node|Management|Data|Loopback|
|---|---|---|---|
|R1|eth0 .1|eth1 10.0.12.1, eth2 10.0.13.1|1.1.1.1|
|R2|ether1 .2|ether2 10.0.12.2, ether3 10.0.23.1, ether4 192.168.10.1|2.2.2.2|
|R3|ether1 .3|ether2 10.0.13.2, ether3 10.0.23.2, ether4 192.168.20.1|3.3.3.3|
|SW-MGMT|Vlan1 .254|-|-|
|Zabbix|enp0s8 .10|-|-|
|PC1|-|192.168.10.10|-|
|PC2|-|192.168.20.10|-|

Management addresses are in `192.168.100.0/24`.

Switch ports: Fa1/0 = R1, Fa1/1 = R2, Fa1/2 = R3, Fa1/3 = Zabbix.

## Configuration

### R1 (VyOS)

```
set system host-name R1
set interfaces ethernet eth0 address 192.168.100.1/24
set interfaces ethernet eth1 address 10.0.12.1/30
set interfaces ethernet eth2 address 10.0.13.1/30
set interfaces loopback lo address 1.1.1.1/32
set protocols bgp system-as 65001
set protocols bgp parameters router-id 1.1.1.1
set protocols bgp neighbor 10.0.12.2 remote-as 65002
set protocols bgp neighbor 10.0.12.2 address-family ipv4-unicast
set protocols bgp neighbor 10.0.13.2 remote-as 65002
set protocols bgp neighbor 10.0.13.2 address-family ipv4-unicast
set protocols bgp address-family ipv4-unicast network 1.1.1.1/32
set service snmp community public authorization ro
set system frr snmp bgpd
```

Run `commit`, `save`, and then `reboot`. The reboot is required for the SNMP BGP module to load.

### R2 (MikroTik)

```
/system identity set name=R2
/ip address
add address=192.168.100.2/24 interface=ether1
add address=10.0.12.2/30 interface=ether2
add address=10.0.23.1/30 interface=ether3
add address=192.168.10.1/24 interface=ether4
add address=2.2.2.2/32 interface=lo
/ip firewall address-list
add list=bgp-net address=2.2.2.2/32
add list=bgp-net address=192.168.10.0/24
/routing bgp instance
add name=bgp1 as=65002 router-id=2.2.2.2
/routing bgp connection
add name=to-R1 instance=bgp1 local.role=ebgp remote.address=10.0.12.1 remote.as=65001 output.network=bgp-net
add name=to-R3 instance=bgp1 local.role=ibgp remote.address=10.0.23.2 remote.as=65002 output.network=bgp-net nexthop-choice=force-self
/snmp set enabled=yes
```

### R3 (MikroTik)

```
/system identity set name=R3
/ip address
add address=192.168.100.3/24 interface=ether1
add address=10.0.13.2/30 interface=ether2
add address=10.0.23.2/30 interface=ether3
add address=192.168.20.1/24 interface=ether4
add address=3.3.3.3/32 interface=lo
/ip firewall address-list
add list=bgp-net address=3.3.3.3/32
add list=bgp-net address=192.168.20.0/24
/routing bgp instance
add name=bgp1 as=65002 router-id=3.3.3.3
/routing bgp connection
add name=to-R1 instance=bgp1 local.role=ebgp remote.address=10.0.13.1 remote.as=65001 output.network=bgp-net
add name=to-R2 instance=bgp1 local.role=ibgp remote.address=10.0.23.1 remote.as=65002 output.network=bgp-net nexthop-choice=force-self
/snmp set enabled=yes
```

### SW-MGMT (Cisco)

```
hostname SW-MGMT
no ip routing
interface range fastEthernet 1/0 - 4
 switchport mode access
 no shutdown
interface vlan 1
 ip address 192.168.100.254 255.255.255.0
 no shutdown
snmp-server community public RO
```

### PC1 and PC2 (VPCS)

```
ip 192.168.10.10/24 192.168.10.1    # PC1
ip 192.168.20.10/24 192.168.20.1    # PC2
save
```

### Debian (`/etc/network/interfaces`)

```
auto enp0s8
iface enp0s8 inet static
  address 192.168.100.10/24
  post-up ip route add 192.168.10.0/24 via 192.168.100.2
  post-up ip route add 192.168.20.0/24 via 192.168.100.3
```

The static routes give Zabbix a return path to the client networks.

VirtualBox settings: Adapter 1 is NAT with port forwarding from `127.0.0.1:8080` to guest port 80. Adapter 2 is used by GNS3 to attach the VM to the management switch.

## Monitoring with Zabbix

The web interface is available at `http://127.0.0.1:8080/zabbix`.

|Host|Template|
|---|---|
|R1|Network interfaces by SNMP|
|R2, R3|MikroTik by SNMP|
|SW-MGMT|Cisco IOS by SNMP|
|PC1, PC2|ICMP Ping|
|Zabbix server|Linux by Zabbix agent|

BGP peer items on R1 (SNMP agent, 30-second interval):

|Key|OID|Trigger|
|---|---|---|
|`bgp.peer.r2`|`get[1.3.6.1.2.1.15.3.1.2.10.0.12.2]`|`last(/R1/bgp.peer.r2)<>6`|
|`bgp.peer.r3`|`get[1.3.6.1.2.1.15.3.1.2.10.0.13.2]`|`last(/R1/bgp.peer.r3)<>6`|

A value of `6` means the BGP session is in the _Established_ state. Any other value fires the trigger.

RouterOS does not expose BGP peer state through SNMP, so the eBGP sessions are monitored from R1.

## Testing

1. Run `show bgp summary` on R1 and `/routing bgp session print` on R2 and R3.
2. Ping between the PCs and to `1.1.1.1`.
3. On R1, shut down a peer: `set protocols bgp neighbor 10.0.12.2 shutdown`, then `commit`.
4. Check the alert under **Monitoring → Problems**.
5. Restore the peer: `delete protocols bgp neighbor 10.0.12.2 shutdown`, then `commit`.

