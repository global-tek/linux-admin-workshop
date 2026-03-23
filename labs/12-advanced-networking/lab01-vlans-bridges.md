# Lab 01: VLANs and Network Bridges

**Estimated Time:** 75 minutes

## Objective
In this lab, you will learn to configure VLANs (Virtual LANs), create and manage network bridges, understand VLAN tagging (802.1Q), connect virtual interfaces, and build complex network topologies using Linux bridge capabilities.

## Prerequisites
- Understanding of network fundamentals
- Basic IP networking knowledge
- Root/sudo access
- iproute2 package installed

## Part 1: Network Bridges

### 1.1 Creating a Simple Bridge

```bash
# Check current network interfaces
ip link show

# Create a bridge
sudo ip link add name br0 type bridge

# Verify bridge creation
ip link show br0
brctl show 2>/dev/null || echo "brctl not installed"

# Bring bridge up
sudo ip link set br0 up

# Assign IP address to bridge
sudo ip addr add 192.168.100.1/24 dev br0

# Check bridge status
ip addr show br0
```

**Question:** Why would you assign an IP address to a bridge interface?

### 1.2 Adding Interfaces to Bridge

```bash
# Create virtual ethernet pair (veth)
sudo ip link add veth0 type veth peer name veth1

# Bring interfaces up
sudo ip link set veth0 up
sudo ip link set veth1 up

# Add veth0 to bridge
sudo ip link set veth0 master br0

# Verify
ip link show master br0

# Assign IP to veth1 (the peer)
sudo ip addr add 192.168.100.10/24 dev veth1

# Test connectivity
ping -c 3 192.168.100.10

# Check bridge forwarding database
bridge fdb show br br0
```

### 1.3 Bridge Management with brctl

```bash
# Install bridge-utils if not available
sudo apt install -y bridge-utils

# Show all bridges
brctl show

# Show bridge details
brctl showmacs br0
brctl showstp br0

# Enable/disable STP (Spanning Tree Protocol)
sudo brctl stp br0 on
brctl showstp br0

sudo brctl stp br0 off

# Set bridge parameters
sudo brctl setfd br0 4  # Forward delay
sudo brctl hello br0 2  # Hello time
sudo brctl maxage br0 10  # Max age

# Show current settings
brctl showstp br0
```

### 1.4 Bridge Exercise: Multi-Interface Setup

```bash
# Create multiple veth pairs
sudo ip link add veth0 type veth peer name veth0-br
sudo ip link add veth1 type veth peer name veth1-br
sudo ip link add veth2 type veth peer name veth2-br

# Bring all up
for i in 0 1 2; do
    sudo ip link set veth${i} up
    sudo ip link set veth${i}-br up
done

# Add bridge-side interfaces to bridge
for i in 0 1 2; do
    sudo ip link set veth${i}-br master br0
done

# Configure IPs on the other ends
sudo ip addr add 192.168.100.11/24 dev veth0
sudo ip addr add 192.168.100.12/24 dev veth1
sudo ip addr add 192.168.100.13/24 dev veth2

# Test connectivity
ping -c 2 192.168.100.11
ping -c 2 192.168.100.12
ping -c 2 192.168.100.13

# Show bridge members
bridge link show

# Cleanup
for i in 0 1 2; do
    sudo ip link delete veth${i}
done
sudo ip link delete br0
```

## Part 2: VLAN Configuration

### 2.1 Understanding VLANs

```bash
# Load 8021q module (VLAN support)
sudo modprobe 8021q

# Verify module is loaded
lsmod | grep 8021q

# Make it load on boot
echo "8021q" | sudo tee -a /etc/modules

# Check VLAN capabilities
cat /proc/net/vlan/config
```

### 2.2 Creating VLANs

```bash
# Create a dummy interface for testing
sudo ip link add dummy0 type dummy
sudo ip link set dummy0 up

# Create VLAN 10 on dummy0
sudo ip link add link dummy0 name dummy0.10 type vlan id 10

# Create VLAN 20 on dummy0
sudo ip link add link dummy0 name dummy0.20 type vlan id 20

# Bring VLANs up
sudo ip link set dummy0.10 up
sudo ip link set dummy0.20 up

# Assign IP addresses
sudo ip addr add 10.0.10.1/24 dev dummy0.10
sudo ip addr add 10.0.20.1/24 dev dummy0.20

# Verify VLAN configuration
ip -d link show dummy0.10
ip -d link show dummy0.20

# Check VLAN information
cat /proc/net/vlan/config
cat /proc/net/vlan/dummy0.10
cat /proc/net/vlan/dummy0.20
```

### 2.3 VLAN with veth Pairs

```bash
# Create veth pairs for VLAN testing
sudo ip link add veth10 type veth peer name veth10-trunk
sudo ip link add veth20 type veth peer name veth20-trunk

# Bring interfaces up
sudo ip link set veth10 up
sudo ip link set veth10-trunk up
sudo ip link set veth20 up
sudo ip link set veth20-trunk up

# Create VLANs on trunk side
sudo ip link add link veth10-trunk name veth10-trunk.10 type vlan id 10
sudo ip link add link veth20-trunk name veth20-trunk.20 type vlan id 20

# Bring VLAN interfaces up
sudo ip link set veth10-trunk.10 up
sudo ip link set veth20-trunk.20 up

# Configure IP addresses
sudo ip addr add 172.16.10.1/24 dev veth10
sudo ip addr add 172.16.10.2/24 dev veth10-trunk.10

sudo ip addr add 172.16.20.1/24 dev veth20
sudo ip addr add 172.16.20.2/24 dev veth20-trunk.20

# Test VLAN connectivity
ping -c 3 172.16.10.2
ping -c 3 172.16.20.2

# Show VLAN configuration
ip -d link show type vlan

# Cleanup
sudo ip link delete veth10
sudo ip link delete veth20
```

### 2.4 VLAN Script for Multiple VLANs

```bash
cat > create-vlans.sh << 'EOF'
#!/bin/bash

# VLAN configuration script

INTERFACE=${1:-dummy0}
VLANS="10 20 30 40"
BASE_NET="192.168"

echo "Creating VLANs on $INTERFACE"

# Ensure interface exists and is up
if ! ip link show $INTERFACE &>/dev/null; then
    echo "Creating $INTERFACE"
    sudo ip link add $INTERFACE type dummy
fi
sudo ip link set $INTERFACE up

# Create VLANs
for vlan in $VLANS; do
    VLAN_IF="${INTERFACE}.${vlan}"
    
    echo "Creating VLAN $vlan ($VLAN_IF)"
    sudo ip link add link $INTERFACE name $VLAN_IF type vlan id $vlan
    sudo ip link set $VLAN_IF up
    sudo ip addr add ${BASE_NET}.${vlan}.1/24 dev $VLAN_IF
    
    echo "  IP: ${BASE_NET}.${vlan}.1/24"
done

# Show configuration
echo -e "\n=== VLAN Configuration ==="
ip -d link show type vlan

echo -e "\n=== IP Addresses ==="
for vlan in $VLANS; do
    ip addr show ${INTERFACE}.${vlan}
done

EOF

chmod +x create-vlans.sh
./create-vlans.sh
```

## Part 3: Combining Bridges and VLANs

### 3.1 VLAN-Aware Bridge

```bash
# Create bridge
sudo ip link add br-vlan type bridge
sudo ip link set br-vlan up

# Create veth pairs
sudo ip link add veth-a type veth peer name veth-a-br
sudo ip link add veth-b type veth peer name veth-b-br

# Bring up interfaces
sudo ip link set veth-a up
sudo ip link set veth-a-br up
sudo ip link set veth-b up
sudo ip link set veth-b-br up

# Add to bridge
sudo ip link set veth-a-br master br-vlan
sudo ip link set veth-b-br master br-vlan

# Configure VLANs on endpoints
sudo ip link add link veth-a name veth-a.100 type vlan id 100
sudo ip link add link veth-b name veth-b.100 type vlan id 100

sudo ip link set veth-a.100 up
sudo ip link set veth-b.100 up

# Assign IPs in same VLAN
sudo ip addr add 10.0.100.10/24 dev veth-a.100
sudo ip addr add 10.0.100.20/24 dev veth-b.100

# Test connectivity
ping -c 3 10.0.100.20

# Check bridge forwarding
bridge fdb show br br-vlan

# Cleanup
sudo ip link delete br-vlan
sudo ip link delete veth-a
sudo ip link delete veth-b
```

### 3.2 VLAN Filtering on Bridge

```bash
# Create VLAN-aware bridge
sudo ip link add br-filter type bridge vlan_filtering 1
sudo ip link set br-filter up

# Create veth pairs
sudo ip link add veth0 type veth peer name veth0-br
sudo ip link add veth1 type veth peer name veth1-br

# Bring up
sudo ip link set veth0 up
sudo ip link set veth0-br up
sudo ip link set veth1 up
sudo ip link set veth1-br up

# Add to bridge
sudo ip link set veth0-br master br-filter
sudo ip link set veth1-br master br-filter

# Configure VLAN membership
# veth0-br: VLAN 10 (untagged)
# veth1-br: VLAN 10 (untagged)
bridge vlan add vid 10 dev veth0-br pvid untagged
bridge vlan add vid 10 dev veth1-br pvid untagged

# Show VLAN configuration
bridge vlan show

# Configure IPs
sudo ip addr add 192.168.10.1/24 dev veth0
sudo ip addr add 192.168.10.2/24 dev veth1

# Test
ping -c 2 192.168.10.2

# Cleanup
sudo ip link delete br-filter
sudo ip link delete veth0
sudo ip link delete veth1
```

## Part 4: Practical Network Topologies

### 4.1 Multi-VLAN Network Setup

```bash
cat > setup-multi-vlan.sh << 'EOF'
#!/bin/bash

# Create comprehensive VLAN network
set -e

echo "=== Creating Multi-VLAN Network ==="

# Create bridge
echo "Creating bridge..."
sudo ip link add br-multi type bridge
sudo ip link set br-multi up

# Create hosts in different VLANs
create_host() {
    local name=$1
    local vlan=$2
    local ip=$3
    
    echo "Creating host $name in VLAN $vlan"
    
    # Create veth pair
    sudo ip link add ${name} type veth peer name ${name}-br
    
    # Bring up
    sudo ip link set ${name} up
    sudo ip link set ${name}-br up
    
    # Add to bridge
    sudo ip link set ${name}-br master br-multi
    
    # Create VLAN interface
    sudo ip link add link ${name} name ${name}.${vlan} type vlan id ${vlan}
    sudo ip link set ${name}.${vlan} up
    
    # Configure IP
    sudo ip addr add ${ip}/24 dev ${name}.${vlan}
}

# Create hosts
create_host host1 10 192.168.10.11
create_host host2 10 192.168.10.12
create_host host3 20 192.168.20.21
create_host host4 20 192.168.20.22

echo -e "\n=== Network Topology ==="
echo "VLAN 10: host1 (192.168.10.11), host2 (192.168.10.12)"
echo "VLAN 20: host3 (192.168.20.21), host4 (192.168.20.22)"

echo -e "\n=== Testing Connectivity ==="
echo "VLAN 10 (should work):"
sudo ip netns exec default ping -c 2 -I host1.10 192.168.10.12 2>&1 | grep -E "packet|bytes"

echo -e "\nVLAN 20 (should work):"
sudo ip netns exec default ping -c 2 -I host3.20 192.168.20.22 2>&1 | grep -E "packet|bytes"

echo -e "\nCross-VLAN (should fail):"
sudo ip netns exec default ping -c 2 -W 1 -I host1.10 192.168.20.21 2>&1 | grep -E "packet|unreachable" || echo "No route (expected)"

echo -e "\n=== Bridge Status ==="
bridge link show br br-multi

EOF

chmod +x setup-multi-vlan.sh
# ./setup-multi-vlan.sh  # Run when ready

echo "Multi-VLAN setup script created"
```

### 4.2 Complete Cleanup Script

```bash
cat > cleanup-network.sh << 'EOF'
#!/bin/bash

echo "=== Cleaning up network configuration ==="

# Remove all VLAN interfaces
for vlan in $(ip -d link show type vlan | grep -o 'dummy[0-9].[0-9]\+' | sort -u); do
    echo "Removing VLAN $vlan"
    sudo ip link delete $vlan
done

# Remove dummy interfaces
for dummy in $(ip link show type dummy | grep -o 'dummy[0-9]'); do
    echo "Removing $dummy"
    sudo ip link delete $dummy
done

# Remove veth pairs
for veth in $(ip link show type veth | grep -o 'veth[^@]*' | grep -v @ | sort -u); do
    echo "Removing $veth"
    sudo ip link delete $veth 2>/dev/null || true
done

# Remove bridges
for br in $(ip link show type bridge | grep -o 'br-[^ ]*\|br[0-9]'); do
    echo "Removing bridge $br"
    sudo ip link delete $br 2>/dev/null || true
done

echo "Cleanup complete"

EOF

chmod +x cleanup-network.sh
```

## Challenge Exercises

### Challenge 1: Inter-VLAN Routing

Configure routing between VLANs:

**Task:**
1. Create two VLANs (VLAN 10 and VLAN 20)
2. Create hosts in each VLAN
3. Configure Linux router to route between VLANs
4. Test connectivity between VLANs
5. Verify routing table

<details>
<summary>Hint</summary>

Create bridge with VLANs, enable IP forwarding (`echo 1 > /proc/sys/net/ipv4/ip_forward`), add routes for each VLAN subnet.
</details>

### Challenge 2: VLAN Trunk

Implement a VLAN trunk port:

**Task:**
1. Create trunk interface carrying multiple VLANs
2. Create access ports in different VLANs
3. Test tagged/untagged traffic
4. Verify VLAN isolation
5. Monitor VLAN traffic with tcpdump

<details>
<summary>Hint</summary>

Use bridge with VLAN filtering, configure trunk port with multiple VLANs, use `bridge vlan` commands, capture with `tcpdump -i <if> -e vlan`.
</details>

### Challenge 3: Bridge with STP

Configure Spanning Tree Protocol on bridge:

**Task:**
1. Create redundant bridge topology
2. Enable STP
3. Identify root bridge
4. Test failover
5. Monitor STP state changes

<details>
<summary>Hint</summary>

Use `brctl stp <br> on`, create loops with bridges, use `brctl showstp` to monitor, disconnect links to test failover.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create and configure network bridges
- [ ] Add interfaces to bridges
- [ ] Understand bridge forwarding
- [ ] Load and use 8021q VLAN module
- [ ] Create VLAN interfaces
- [ ] Configure VLAN tagging
- [ ] Combine bridges with VLANs
- [ ] Create VLAN-aware bridges
- [ ] Test VLAN isolation
- [ ] Clean up network configuration

## Quick Reference

```bash
# Bridges
ip link add <name> type bridge       # Create bridge
ip link set <if> master <bridge>     # Add interface to bridge
ip link set <if> nomaster             # Remove from bridge
bridge fdb show br <bridge>          # Show forwarding database
bridge link show                      # Show bridge ports

# VLANs
modprobe 8021q                               # Load VLAN module
ip link add link <if> name <if>.<vid> type vlan id <vid>  # Create VLAN
ip -d link show type vlan                    # Show VLANs
cat /proc/net/vlan/config                    # VLAN configuration

# VLAN on Bridge
bridge vlan add vid <vid> dev <if>           # Add VLAN to port
bridge vlan del vid <vid> dev <if>           # Remove VLAN from port
bridge vlan show                              # Show VLAN configuration

# Legacy brctl
brctl addbr <name>                   # Create bridge
brctl addif <bridge> <if>            # Add interface
brctl show                            # Show bridges
brctl stp <bridge> on/off            # Enable/disable STP
```

## Cleanup

```bash
./cleanup-network.sh
rm -f create-vlans.sh setup-multi-vlan.sh cleanup-network.sh
```

## Additional Resources

- `man ip-link` - Network device configuration
- `man bridge` - Bridge administration
- IEEE 802.1Q - VLAN standard
- `man brctl` - Bridge control utility
- Linux Bridge documentation

---

**Next Lab:** [Lab 02: iptables and Firewall](lab02-iptables.md)
