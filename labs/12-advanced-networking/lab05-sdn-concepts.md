# Lab 05: Software-Defined Networking Concepts

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn the fundamentals of Software-Defined Networking (SDN), understand the separation of control and data planes, work with Open vSwitch, explore basic SDN controllers, and implement virtual network topologies.

## Prerequisites
- Completion of Labs 01-04
- Understanding of traditional networking
- Root/sudo access
- Open vSwitch installed

## Part 1: SDN Fundamentals and Architecture

### 1.1 Introduction to SDN

```bash
# Create SDN concepts overview
cat > sdn-overview.sh << 'EOF'
#!/bin/bash

cat << 'CONCEPTS'
=== Software-Defined Networking (SDN) Concepts ===

1. Traditional Networking:
   - Control plane and data plane tightly coupled
   - Distributed decision-making in each device
   - Configuration per-device
   - Limited programmability

2. SDN Architecture:
   - Separation of control and data planes
   - Centralized control plane (SDN Controller)
   - Programmable data plane (switches)
   - Southbound API (e.g., OpenFlow)
   - Northbound API (REST, etc.)

3. SDN Layers:
   ┌─────────────────────────────────────┐
   │   Application Layer                 │
   │   (Network Apps, Orchestration)     │
   ├─────────────────────────────────────┤
   │   Control Layer (SDN Controller)    │
   │   - Flow Management                 │
   │   - Topology Discovery              │
   │   - Path Computation                │
   ├─────────────────────────────────────┤
   │   Infrastructure Layer              │
   │   (OpenFlow Switches, OVS)          │
   └─────────────────────────────────────┘

4. Key Benefits:
   - Centralized network control
   - Programmability
   - Automation
   - Network virtualization
   - Dynamic flow management
   - Vendor independence

5. Common Protocols:
   - OpenFlow: Control-to-switch protocol
   - OVSDB: Management protocol
   - NetConf: Network configuration
   - gRPC: Modern RPC framework

CONCEPTS

EOF

chmod +x sdn-overview.sh
./sdn-overview.sh
```

**Question:** How does SDN's separation of control and data planes differ from traditional networking?

### 1.2 Installing Open vSwitch

```bash
# Install and configure Open vSwitch
cat > install-ovs.sh << 'EOF'
#!/bin/bash

echo "=== Installing Open vSwitch ==="

# Install OVS
echo "1. Installing packages..."
sudo apt update
sudo apt install -y openvswitch-switch openvswitch-common

# Start OVS service
echo -e "\n2. Starting Open vSwitch..."
sudo systemctl start openvswitch-switch
sudo systemctl enable openvswitch-switch

# Check status
echo -e "\n3. Service status:"
sudo systemctl status openvswitch-switch --no-pager | head -10

# Check OVS version
echo -e "\n4. OVS version:"
ovs-vsctl --version

# Show initial state
echo -e "\n5. Initial OVS state:"
sudo ovs-vsctl show

echo -e "\n6. OVS daemons running:"
ps aux | grep ovs

EOF

chmod +x install-ovs.sh
./install-ovs.sh
```

### 1.3 Open vSwitch Basic Operations

```bash
# Create OVS basics demonstration
cat > ovs-basics.sh << 'EOF'
#!/bin/bash

echo "=== Open vSwitch Basics ==="

# Create bridge
echo "1. Creating OVS bridge 'br0'..."
sudo ovs-vsctl add-br br0

# Show bridges
echo -e "\n2. List bridges:"
sudo ovs-vsctl list-br

# Show bridge details
echo -e "\n3. Bridge details:"
sudo ovs-vsctl show

# Add port to bridge
echo -e "\n4. Creating internal port..."
sudo ovs-vsctl add-port br0 vport1 -- set interface vport1 type=internal

# List ports
echo -e "\n5. List ports on br0:"
sudo ovs-vsctl list-ports br0

# Show interface details
echo -e "\n6. Interface details:"
sudo ovs-vsctl list interface vport1

# Configure IP on internal port
sudo ip addr add 192.168.100.1/24 dev vport1
sudo ip link set vport1 up

# Show final state
echo -e "\n7. Final OVS state:"
sudo ovs-vsctl show

# Flow table (initially empty)
echo -e "\n8. Flow table:"
sudo ovs-ofctl dump-flows br0

# Cleanup function
cleanup() {
    echo -e "\n9. Cleaning up..."
    sudo ovs-vsctl del-br br0
}

trap cleanup EXIT

EOF

chmod +x ovs-basics.sh
./ovs-basics.sh
```

## Part 2: Open vSwitch Advanced Features

### 2.1 Creating Virtual Network with OVS

```bash
# Create virtual network topology
cat > ovs-network.sh << 'EOF'
#!/bin/bash

echo "=== Creating Virtual Network with OVS ==="

# Cleanup function
cleanup() {
    sudo ip netns del host1 2>/dev/null
    sudo ip netns del host2 2>/dev/null
    sudo ip netns del host3 2>/dev/null
    sudo ovs-vsctl del-br ovsbr0 2>/dev/null
}

cleanup

# Create OVS bridge
echo "1. Creating OVS bridge..."
sudo ovs-vsctl add-br ovsbr0

# Create network namespaces for virtual hosts
echo -e "\n2. Creating network namespaces..."
sudo ip netns add host1
sudo ip netns add host2
sudo ip netns add host3

# Create veth pairs and connect to OVS
echo -e "\n3. Connecting hosts to OVS bridge..."

for i in 1 2 3; do
    # Create veth pair
    sudo ip link add veth$i type veth peer name ovs-veth$i
    
    # Move one end to namespace
    sudo ip link set veth$i netns host$i
    
    # Add other end to OVS bridge
    sudo ovs-vsctl add-port ovsbr0 ovs-veth$i
    
    # Bring up OVS side
    sudo ip link set ovs-veth$i up
    
    # Configure namespace side
    sudo ip netns exec host$i ip addr add 10.0.0.$i/24 dev veth$i
    sudo ip netns exec host$i ip link set veth$i up
    sudo ip netns exec host$i ip link set lo up
done

# Show OVS configuration
echo -e "\n4. OVS configuration:"
sudo ovs-vsctl show

# Show port details
echo -e "\n5. Port details:"
sudo ovs-ofctl show ovsbr0

# Test connectivity
echo -e "\n6. Testing connectivity:"
echo "host1 -> host2:"
sudo ip netns exec host1 ping -c 2 10.0.0.2

echo -e "\nhost2 -> host3:"
sudo ip netns exec host2 ping -c 2 10.0.0.3

# Show learned MAC addresses
echo -e "\n7. MAC address table:"
sudo ovs-appctl fdb/show ovsbr0

# Show flow statistics
echo -e "\n8. Flow statistics:"
sudo ovs-ofctl dump-flows ovsbr0

trap cleanup EXIT

EOF

chmod +x ovs-network.sh
./ovs-network.sh
```

### 2.2 OpenFlow Flow Rules

```bash
# Demonstrate OpenFlow flow rules
cat > openflow-flows.sh << 'EOF'
#!/bin/bash

echo "=== OpenFlow Flow Rules ==="

# Cleanup and setup
cleanup() {
    sudo ip netns del ns1 2>/dev/null
    sudo ip netns del ns2 2>/dev/null
    sudo ovs-vsctl del-br br-flow 2>/dev/null
}

cleanup

# Create bridge
echo "1. Creating OVS bridge..."
sudo ovs-vsctl add-br br-flow

# Create namespaces
sudo ip netns add ns1
sudo ip netns add ns2

# Connect namespaces to bridge
for i in 1 2; do
    sudo ip link add veth$i type veth peer name ovs$i
    sudo ip link set veth$i netns ns$i
    sudo ovs-vsctl add-port br-flow ovs$i
    sudo ip link set ovs$i up
    sudo ip netns exec ns$i ip addr add 10.1.1.$i/24 dev veth$i
    sudo ip netns exec ns$i ip link set veth$i up
    sudo ip netns exec ns$i ip link set lo up
done

# Show default flows
echo -e "\n2. Default flows (normal switching):"
sudo ovs-ofctl dump-flows br-flow

# Test normal operation
echo -e "\n3. Testing normal connectivity:"
sudo ip netns exec ns1 ping -c 2 10.1.1.2

# Delete all flows
echo -e "\n4. Deleting all flows..."
sudo ovs-ofctl del-flows br-flow

# Try to ping (will fail - no flows)
echo -e "\n5. Testing without flows (should fail):"
timeout 3 sudo ip netns exec ns1 ping -c 2 10.1.1.2 || echo "Failed as expected - no flows"

# Add specific flows
echo -e "\n6. Adding specific OpenFlow rules..."

# Get port numbers
PORT1=$(sudo ovs-ofctl show br-flow | grep ovs1 | cut -d'(' -f1 | tr -d ' ')
PORT2=$(sudo ovs-ofctl show br-flow | grep ovs2 | cut -d'(' -f1 | tr -d ' ')

echo "Port ovs1: $PORT1"
echo "Port ovs2: $PORT2"

# Forward traffic between ports
sudo ovs-ofctl add-flow br-flow "in_port=$PORT1,actions=output:$PORT2"
sudo ovs-ofctl add-flow br-flow "in_port=$PORT2,actions=output:$PORT1"

# Show flows
echo -e "\n7. Custom flows:"
sudo ovs-ofctl dump-flows br-flow

# Test connectivity
echo -e "\n8. Testing with custom flows:"
sudo ip netns exec ns1 ping -c 2 10.1.1.2

# Add priority-based flows
echo -e "\n9. Adding priority-based flows..."
sudo ovs-ofctl del-flows br-flow

# Low priority: drop everything
sudo ovs-ofctl add-flow br-flow "priority=0,actions=drop"

# High priority: allow ICMP
sudo ovs-ofctl add-flow br-flow "priority=100,icmp,in_port=$PORT1,actions=output:$PORT2"
sudo ovs-ofctl add-flow br-flow "priority=100,icmp,in_port=$PORT2,actions=output:$PORT1"

# High priority: allow ARP
sudo ovs-ofctl add-flow br-flow "priority=100,arp,in_port=$PORT1,actions=output:$PORT2"
sudo ovs-ofctl add-flow br-flow "priority=100,arp,in_port=$PORT2,actions=output:$PORT1"

echo -e "\n10. Priority-based flows:"
sudo ovs-ofctl dump-flows br-flow

# Test (ICMP should work)
echo -e "\n11. Testing with priority flows:"
sudo ip netns exec ns1 ping -c 2 10.1.1.2

trap cleanup EXIT

EOF

chmod +x openflow-flows.sh
./openflow-flows.sh
```

### 2.3 VLAN Configuration with OVS

```bash
# Create VLAN setup with OVS
cat > ovs-vlans.sh << 'EOF'
#!/bin/bash

echo "=== VLANs with Open vSwitch ==="

# Cleanup
cleanup() {
    for i in {1..4}; do
        sudo ip netns del host$i 2>/dev/null
    done
    sudo ovs-vsctl del-br br-vlan 2>/dev/null
}

cleanup

# Create bridge
echo "1. Creating OVS bridge..."
sudo ovs-vsctl add-br br-vlan

# Create hosts in different VLANs
echo -e "\n2. Creating hosts in VLANs 10 and 20..."

# VLAN 10: host1, host2
for i in 1 2; do
    sudo ip netns add host$i
    sudo ip link add veth$i type veth peer name ovs$i
    sudo ip link set veth$i netns host$i
    sudo ovs-vsctl add-port br-vlan ovs$i tag=10
    sudo ip link set ovs$i up
    sudo ip netns exec host$i ip addr add 10.10.10.$i/24 dev veth$i
    sudo ip netns exec host$i ip link set veth$i up
    sudo ip netns exec host$i ip link set lo up
    echo "Created host$i in VLAN 10 (10.10.10.$i)"
done

# VLAN 20: host3, host4
for i in 3 4; do
    sudo ip netns add host$i
    sudo ip link add veth$i type veth peer name ovs$i
    sudo ip link set veth$i netns host$i
    sudo ovs-vsctl add-port br-vlan ovs$i tag=20
    sudo ip link set ovs$i up
    sudo ip netns exec host$i ip addr add 10.10.20.$i/24 dev veth$i
    sudo ip netns exec host$i ip link set veth$i up
    sudo ip netns exec host$i ip link set lo up
    echo "Created host$i in VLAN 20 (10.10.20.$i)"
done

# Show OVS configuration
echo -e "\n3. OVS configuration with VLANs:"
sudo ovs-vsctl show

# Show port VLAN assignments
echo -e "\n4. Port VLAN assignments:"
for port in ovs1 ovs2 ovs3 ovs4; do
    VLAN=$(sudo ovs-vsctl get port $port tag)
    echo "Port $port: VLAN $VLAN"
done

# Test intra-VLAN connectivity
echo -e "\n5. Testing intra-VLAN connectivity (should work):"
echo "VLAN 10: host1 -> host2"
sudo ip netns exec host1 ping -c 2 10.10.10.2

echo -e "\nVLAN 20: host3 -> host4"
sudo ip netns exec host3 ping -c 2 10.10.20.4

# Test inter-VLAN connectivity
echo -e "\n6. Testing inter-VLAN connectivity (should fail):"
echo "host1 (VLAN 10) -> host3 (VLAN 20)"
timeout 3 sudo ip netns exec host1 ping -c 2 10.10.20.3 || echo "Failed as expected - different VLANs"

# Show flows
echo -e "\n7. VLAN flow rules:"
sudo ovs-ofctl dump-flows br-vlan

trap cleanup EXIT

EOF

chmod +x ovs-vlans.sh
./ovs-vlans.sh
```

## Part 3: SDN Controller Integration

### 3.1 Simple SDN Controller (Python)

```bash
# Create simple SDN controller using Ryu
cat > install-ryu.sh << 'EOF'
#!/bin/bash

echo "=== Installing Ryu SDN Controller ==="

# Install dependencies
echo "1. Installing dependencies..."
sudo apt install -y python3-pip python3-dev

# Install Ryu
echo -e "\n2. Installing Ryu..."
pip3 install ryu

# Verify installation
echo -e "\n3. Ryu version:"
ryu-manager --version

echo -e "\nRyu installed successfully!"
echo "Sample controllers available at: /usr/local/lib/python3.*/dist-packages/ryu/app/"

EOF

chmod +x install-ryu.sh

# Create simple L2 learning switch controller
cat > l2_switch.py << 'EOF'
from ryu.base import app_manager
from ryu.controller import ofp_event
from ryu.controller.handler import CONFIG_DISPATCHER, MAIN_DISPATCHER
from ryu.controller.handler import set_ev_cls
from ryu.ofproto import ofproto_v1_3
from ryu.lib.packet import packet, ethernet, ether_types

class SimpleSwitch13(app_manager.RyuApp):
    OFP_VERSIONS = [ofproto_v1_3.OFP_VERSION]

    def __init__(self, *args, **kwargs):
        super(SimpleSwitch13, self).__init__(*args, **kwargs)
        self.mac_to_port = {}

    @set_ev_cls(ofp_event.EventOFPSwitchFeatures, CONFIG_DISPATCHER)
    def switch_features_handler(self, ev):
        datapath = ev.msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        # Install table-miss flow entry
        match = parser.OFPMatch()
        actions = [parser.OFPActionOutput(ofproto.OFPP_CONTROLLER,
                                          ofproto.OFPCML_NO_BUFFER)]
        self.add_flow(datapath, 0, match, actions)

    def add_flow(self, datapath, priority, match, actions):
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        inst = [parser.OFPInstructionActions(ofproto.OFPIT_APPLY_ACTIONS,
                                             actions)]
        mod = parser.OFPFlowMod(datapath=datapath, priority=priority,
                                match=match, instructions=inst)
        datapath.send_msg(mod)

    @set_ev_cls(ofp_event.EventOFPPacketIn, MAIN_DISPATCHER)
    def _packet_in_handler(self, ev):
        msg = ev.msg
        datapath = msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser
        in_port = msg.match['in_port']

        pkt = packet.Packet(msg.data)
        eth = pkt.get_protocols(ethernet.ethernet)[0]

        if eth.ethertype == ether_types.ETH_TYPE_LLDP:
            return

        dst = eth.dst
        src = eth.src
        dpid = datapath.id

        self.mac_to_port.setdefault(dpid, {})

        self.logger.info("packet in %s %s %s %s", dpid, src, dst, in_port)

        # Learn MAC address
        self.mac_to_port[dpid][src] = in_port

        if dst in self.mac_to_port[dpid]:
            out_port = self.mac_to_port[dpid][dst]
        else:
            out_port = ofproto.OFPP_FLOOD

        actions = [parser.OFPActionOutput(out_port)]

        # Install flow to avoid packet_in next time
        if out_port != ofproto.OFPP_FLOOD:
            match = parser.OFPMatch(in_port=in_port, eth_dst=dst)
            self.add_flow(datapath, 1, match, actions)

        data = None
        if msg.buffer_id == ofproto.OFP_NO_BUFFER:
            data = msg.data

        out = parser.OFPPacketOut(datapath=datapath, buffer_id=msg.buffer_id,
                                  in_port=in_port, actions=actions, data=data)
        datapath.send_msg(out)
EOF

echo "Created l2_switch.py - Simple L2 learning switch controller"
```

### 3.2 Connecting OVS to Controller

```bash
# Create script to connect OVS to Ryu controller
cat > ovs-controller.sh << 'EOF'
#!/bin/bash

echo "=== Connecting OVS to SDN Controller ==="

# Cleanup
cleanup() {
    sudo ip netns del h1 2>/dev/null
    sudo ip netns del h2 2>/dev/null
    sudo ovs-vsctl del-br br-sdn 2>/dev/null
    pkill -f "ryu-manager"
}

cleanup

# Create OVS bridge
echo "1. Creating OVS bridge in OpenFlow 1.3 mode..."
sudo ovs-vsctl add-br br-sdn
sudo ovs-vsctl set bridge br-sdn protocols=OpenFlow13

# Set controller
echo -e "\n2. Setting controller to localhost:6653..."
sudo ovs-vsctl set-controller br-sdn tcp:127.0.0.1:6653

# Create test hosts
echo -e "\n3. Creating test hosts..."
for i in 1 2; do
    sudo ip netns add h$i
    sudo ip link add veth$i type veth peer name ovs-h$i
    sudo ip link set veth$i netns h$i
    sudo ovs-vsctl add-port br-sdn ovs-h$i
    sudo ip link set ovs-h$i up
    sudo ip netns exec h$i ip addr add 10.0.0.$i/24 dev veth$i
    sudo ip netns exec h$i ip link set veth$i up
    sudo ip netns exec h$i ip link set lo up
done

# Show OVS configuration
echo -e "\n4. OVS configuration:"
sudo ovs-vsctl show

# Show controller connection status
echo -e "\n5. Controller connection:"
sudo ovs-vsctl get-controller br-sdn

echo -e "\n6. Start Ryu controller with:"
echo "   ryu-manager l2_switch.py"
echo ""
echo "7. Then test connectivity:"
echo "   sudo ip netns exec h1 ping 10.0.0.2"

echo -e "\n8. Monitor flows with:"
echo "   watch -n 1 'sudo ovs-ofctl dump-flows br-sdn'"

trap cleanup EXIT

# Wait for user
read -p "Press Enter to cleanup..."

EOF

chmod +x ovs-controller.sh
```

### 3.3 Custom Flow Controller

```bash
# Create custom flow controller
cat > custom_controller.py << 'EOF'
from ryu.base import app_manager
from ryu.controller import ofp_event
from ryu.controller.handler import CONFIG_DISPATCHER, MAIN_DISPATCHER
from ryu.controller.handler import set_ev_cls
from ryu.ofproto import ofproto_v1_3
from ryu.lib.packet import packet, ethernet, ipv4, arp

class CustomController(app_manager.RyuApp):
    OFP_VERSIONS = [ofproto_v1_3.OFP_VERSION]

    def __init__(self, *args, **kwargs):
        super(CustomController, self).__init__(*args, **kwargs)

    @set_ev_cls(ofp_event.EventOFPSwitchFeatures, CONFIG_DISPATCHER)
    def switch_features_handler(self, ev):
        datapath = ev.msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        # Table-miss: send to controller
        match = parser.OFPMatch()
        actions = [parser.OFPActionOutput(ofproto.OFPP_CONTROLLER,
                                          ofproto.OFPCML_NO_BUFFER)]
        self.add_flow(datapath, 0, match, actions)

        # Allow ARP
        match = parser.OFPMatch(eth_type=0x0806)
        actions = [parser.OFPActionOutput(ofproto.OFPP_FLOOD)]
        self.add_flow(datapath, 100, match, actions)

        self.logger.info("Switch connected: %016x", datapath.id)

    def add_flow(self, datapath, priority, match, actions, timeout=0):
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        inst = [parser.OFPInstructionActions(ofproto.OFPIT_APPLY_ACTIONS,
                                             actions)]
        
        if timeout > 0:
            mod = parser.OFPFlowMod(datapath=datapath, priority=priority,
                                    match=match, instructions=inst,
                                    idle_timeout=timeout)
        else:
            mod = parser.OFPFlowMod(datapath=datapath, priority=priority,
                                    match=match, instructions=inst)
        
        datapath.send_msg(mod)

    @set_ev_cls(ofp_event.EventOFPPacketIn, MAIN_DISPATCHER)
    def _packet_in_handler(self, ev):
        msg = ev.msg
        datapath = msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser
        in_port = msg.match['in_port']

        pkt = packet.Packet(msg.data)
        eth = pkt.get_protocols(ethernet.ethernet)[0]
        
        # Get IP packet if present
        ip_pkt = pkt.get_protocol(ipv4.ipv4)
        
        if ip_pkt:
            src_ip = ip_pkt.src
            dst_ip = ip_pkt.dst
            
            self.logger.info("IP packet: %s -> %s (port %s)", 
                           src_ip, dst_ip, in_port)
            
            # Example: Block traffic to specific IP
            if dst_ip == "10.0.0.100":
                self.logger.info("Blocking traffic to %s", dst_ip)
                return
            
            # Example: Rate limit ICMP
            if ip_pkt.proto == 1:  # ICMP
                self.logger.info("ICMP packet detected")
        
        # Normal forwarding (flood for now)
        actions = [parser.OFPActionOutput(ofproto.OFPP_FLOOD)]
        
        data = None
        if msg.buffer_id == ofproto.OFP_NO_BUFFER:
            data = msg.data

        out = parser.OFPPacketOut(datapath=datapath, buffer_id=msg.buffer_id,
                                  in_port=in_port, actions=actions, data=data)
        datapath.send_msg(out)
EOF

echo "Created custom_controller.py with IP filtering example"
```

## Part 4: Virtual Network Topologies

### 4.1 Creating Complex SDN Topology

```bash
# Create complex SDN topology
cat > sdn-topology.sh << 'EOF'
#!/bin/bash

echo "=== Complex SDN Topology ==="

# Cleanup
cleanup() {
    for i in {1..6}; do
        sudo ip netns del host$i 2>/dev/null
    done
    for br in sw1 sw2 sw3; do
        sudo ovs-vsctl del-br $br 2>/dev/null
    done
}

cleanup

# Create three OVS switches
echo "1. Creating three OVS switches..."
for sw in sw1 sw2 sw3; do
    sudo ovs-vsctl add-br $sw
    sudo ovs-vsctl set bridge $sw protocols=OpenFlow13
done

# Create hosts
echo -e "\n2. Creating six hosts (2 per switch)..."
for i in {1..6}; do
    sudo ip netns add host$i
    sudo ip netns exec host$i ip link set lo up
done

# Connect hosts to switches
# host1, host2 -> sw1
for i in 1 2; do
    sudo ip link add veth$i type veth peer name sw1-h$i
    sudo ip link set veth$i netns host$i
    sudo ovs-vsctl add-port sw1 sw1-h$i
    sudo ip link set sw1-h$i up
    sudo ip netns exec host$i ip addr add 10.0.1.$i/24 dev veth$i
    sudo ip netns exec host$i ip link set veth$i up
done

# host3, host4 -> sw2
for i in 3 4; do
    sudo ip link add veth$i type veth peer name sw2-h$i
    sudo ip link set veth$i netns host$i
    sudo ovs-vsctl add-port sw2 sw2-h$i
    sudo ip link set sw2-h$i up
    sudo ip netns exec host$i ip addr add 10.0.2.$((i-2))/24 dev veth$i
    sudo ip netns exec host$i ip link set veth$i up
done

# host5, host6 -> sw3
for i in 5 6; do
    sudo ip link add veth$i type veth peer name sw3-h$i
    sudo ip link set veth$i netns host$i
    sudo ovs-vsctl add-port sw3 sw3-h$i
    sudo ip link set sw3-h$i up
    sudo ip netns exec host$i ip addr add 10.0.3.$((i-4))/24 dev veth$i
    sudo ip netns exec host$i ip link set veth$i up
done

# Connect switches together
echo -e "\n3. Connecting switches..."

# sw1 <-> sw2
sudo ip link add sw1-sw2 type veth peer name sw2-sw1
sudo ovs-vsctl add-port sw1 sw1-sw2
sudo ovs-vsctl add-port sw2 sw2-sw1
sudo ip link set sw1-sw2 up
sudo ip link set sw2-sw1 up

# sw2 <-> sw3
sudo ip link add sw2-sw3 type veth peer name sw3-sw2
sudo ovs-vsctl add-port sw2 sw2-sw3
sudo ovs-vsctl add-port sw3 sw3-sw2
sudo ip link set sw2-sw3 up
sudo ip link set sw3-sw2 up

# sw1 <-> sw3
sudo ip link add sw1-sw3 type veth peer name sw3-sw1
sudo ovs-vsctl add-port sw1 sw1-sw3
sudo ovs-vsctl add-port sw3 sw3-sw1
sudo ip link set sw1-sw3 up
sudo ip link set sw3-sw1 up

# Show topology
echo -e "\n4. Network Topology:"
cat << 'TOPO'
        host1   host2
          |       |
        +-----------+
        |    sw1    |
        +-----------+
         /         \
        /           \
   +-----------+   +-----------+
   |    sw2    |   |    sw3    |
   +-----------+   +-----------+
    |       |       |       |
  host3  host4   host5   host6
TOPO

echo -e "\n5. OVS Configuration:"
for sw in sw1 sw2 sw3; do
    echo -e "\n$sw:"
    sudo ovs-vsctl list-ports $sw
done

echo -e "\n6. Set controllers with:"
echo "   sudo ovs-vsctl set-controller sw1 tcp:127.0.0.1:6653"
echo "   sudo ovs-vsctl set-controller sw2 tcp:127.0.0.1:6653"
echo "   sudo ovs-vsctl set-controller sw3 tcp:127.0.0.1:6653"

trap cleanup EXIT

read -p "Press Enter to cleanup..."

EOF

chmod +x sdn-topology.sh
```

### 4.2 Monitoring SDN Network

```bash
# Create monitoring tools
cat > monitor-sdn.sh << 'EOF'
#!/bin/bash

BRIDGE=${1:-br0}

if ! sudo ovs-vsctl br-exists $BRIDGE 2>/dev/null; then
    echo "Bridge $BRIDGE does not exist"
    echo "Available bridges:"
    sudo ovs-vsctl list-br
    exit 1
fi

echo "=== Monitoring OVS Bridge: $BRIDGE ==="

# Bridge configuration
echo "1. Bridge Configuration:"
sudo ovs-vsctl show

# Ports and interfaces
echo -e "\n2. Ports:"
sudo ovs-vsctl list-ports $BRIDGE

# OpenFlow configuration
echo -e "\n3. OpenFlow Version:"
sudo ovs-vsctl get bridge $BRIDGE protocols

# Controller
echo -e "\n4. Controller:"
sudo ovs-vsctl get-controller $BRIDGE

# Flow tables
echo -e "\n5. Flow Table:"
sudo ovs-ofctl dump-flows $BRIDGE

# Port statistics
echo -e "\n6. Port Statistics:"
sudo ovs-ofctl dump-ports $BRIDGE

# Flow statistics
echo -e "\n7. Flow Statistics:"
sudo ovs-ofctl dump-aggregate $BRIDGE

# MAC address learning
echo -e "\n8. Learned MAC Addresses:"
sudo ovs-appctl fdb/show $BRIDGE

EOF

chmod +x monitor-sdn.sh
```

## Challenge Exercises

### Challenge 1: QoS with OpenFlow

Implement Quality of Service using OpenFlow:

**Task:**
1. Create OVS bridge with multiple hosts
2. Classify traffic (HTTP, SSH, ICMP)
3. Implement priority queues
4. Apply rate limiting per flow
5. Monitor queue statistics

<details>
<summary>Hint</summary>

Use `ovs-vsctl set port` to configure QoS, create queues with different min/max rates, use OpenFlow to match packets and enqueue them to specific queues based on protocol.
</details>

### Challenge 2: Network Slicing

Implement network slicing using OVS:

**Task:**
1. Create multiple virtual networks (slices)
2. Isolate traffic between slices
3. Implement different policies per slice
4. Allow some inter-slice communication
5. Monitor slice performance

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

# Create three network slices
sudo ovs-vsctl add-br slice-switch

# Create namespaces for different slices
for slice in 1 2 3; do
    for host in 1 2; do
        ns=slice${slice}-h${host}
        sudo ip netns add $ns
        sudo ip link add veth-$ns type veth peer name ovs-$ns
        sudo ip link set veth-$ns netns $ns
        sudo ovs-vsctl add-port slice-switch ovs-$ns tag=$((100+slice))
        sudo ip link set ovs-$ns up
        sudo ip netns exec $ns ip addr add 10.${slice}.0.${host}/24 dev veth-$ns
        sudo ip netns exec $ns ip link set veth-$ns up
        sudo ip netns exec $ns ip link set lo up
    done
done

# Test isolation
echo "Testing slice isolation..."
sudo ip netns exec slice1-h1 ping -c 2 10.1.0.2  # Should work (same slice)
sudo ip netns exec slice1-h1 ping -c 2 10.2.0.1 || echo "Isolated as expected"
```
</details>

### Challenge 3: SDN-Based Load Balancer

Create a simple load balancer using SDN:

**Task:**
1. Set up virtual IP for service
2. Create pool of backend servers
3. Implement round-robin or hash-based distribution
4. Handle health checks
5. Dynamic backend addition/removal

<details>
<summary>Hint</summary>

Use OpenFlow groups with select type for load balancing, create flow rules that match VIP and send to group, use bucket actions to distribute to backends, implement controller logic for health  checking.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Understand SDN architecture
- [ ] Install and configure Open vSwitch
- [ ] Create OVS bridges and ports
- [ ] Write basic OpenFlow rules
- [ ] Configure VLANs in OVS
- [ ] Connect OVS to SDN controller
- [ ] Create simple SDN controller
- [ ] Build virtual network topologies
- [ ] Monitor OVS and flows
- [ ] Understand control/data plane separation

## Quick Reference

```bash
# OVS Bridge Management
ovs-vsctl add-br BRIDGE                     # Create bridge
ovs-vsctl del-br BRIDGE                     # Delete bridge
ovs-vsctl list-br                           # List bridges
ovs-vsctl show                              # Show configuration

# Port Management
ovs-vsctl add-port BRIDGE PORT              # Add port
ovs-vsctl del-port BRIDGE PORT              # Delete port
ovs-vsctl list-ports BRIDGE                 # List ports
ovs-vsctl set port PORT tag=VLAN            # Set VLAN tag

# Controller
ovs-vsctl set-controller BRIDGE tcp:IP:PORT # Set controller
ovs-vsctl get-controller BRIDGE             # Get controller
ovs-vsctl del-controller BRIDGE             # Delete controller

# OpenFlow
ovs-ofctl dump-flows BRIDGE                 # Show flows
ovs-ofctl add-flow BRIDGE FLOW              # Add flow
ovs-ofctl del-flows BRIDGE                  # Delete all flows
ovs-ofctl dump-ports BRIDGE                 # Port statistics

# Monitoring
ovs-appctl fdb/show BRIDGE                  # MAC table
ovs-vsctl get bridge BRIDGE protocols       # OpenFlow version
```

## Cleanup

```bash
# Delete all OVS bridges
for br in $(sudo ovs-vsctl list-br); do
    sudo ovs-vsctl del-br $br
done

# Delete namespaces
for ns in $(ip netns list | awk '{print $1}'); do
    sudo ip netns del $ns
done

# Remove scripts
rm -f sdn-overview.sh install-ovs.sh ovs-basics.sh
rm -f ovs-network.sh openflow-flows.sh ovs-vlans.sh
rm -f install-ryu.sh l2_switch.py custom_controller.py
rm -f ovs-controller.sh sdn-topology.sh monitor-sdn.sh

# Stop Ryu if running
pkill -f "ryu-manager"
```

## Additional Resources

- Open vSwitch documentation: www.openvswitch.org
- OpenFlow specification: www.opennetworking.org
- Ryu SDN framework: ryu-sdnorg
- ONF (Open Networking Foundation)
- `man ovs-vsctl`, `man ovs-ofctl`

---

**Congratulations!** You've completed Module 12: Advanced Networking

**Next Module:** [Module 13: Device Drivers](../../13-device-drivers/)
