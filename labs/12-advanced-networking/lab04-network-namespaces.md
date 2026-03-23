# Lab 04: Network Namespaces

**Estimated Time:** 80 minutes

## Objective
In this lab, you will learn to create and manage network namespaces, connect namespaces using virtual network devices, understand how container networking works, and build isolated network environments.

## Prerequisites
- Completion of Labs 01-03
- Understanding of Linux networking
- Root/sudo access
- iproute2 package installed

## Part 1: Network Namespace Fundamentals

### 1.1 Introduction to Network Namespaces

```bash
# List existing network namespaces
ip netns list

# Create network namespaces
sudo ip netns add red
sudo ip netns add blue

# Verify creation
ip netns list

# Show namespace details
ls -l /var/run/netns/

# Execute command in namespace
sudo ip netns exec red ip link show
sudo ip netns exec blue ip link show

# Compare with host
ip link show
```

**Question:** What network interfaces are available in a new network namespace?

### 1.2 Basic Namespace Operations

```bash
# Create demonstration script
cat > netns-basics.sh << 'EOF'
#!/bin/bash

# Cleanup function
cleanup() {
    sudo ip netns del demo 2>/dev/null
}

trap cleanup EXIT

echo "=== Network Namespace Basics ==="

# Create namespace
echo "1. Creating namespace 'demo'"
sudo ip netns add demo

# Execute commands in namespace
echo -e "\n2. Interfaces in namespace:"
sudo ip netns exec demo ip link show

echo -e "\n3. Routing table in namespace:"
sudo ip netns exec demo ip route show

echo -e "\n4. ARP table in namespace:"
sudo ip netns exec demo ip neigh show

# Run interactive shell in namespace
echo -e "\n5. To enter namespace interactively:"
echo "   sudo ip netns exec demo bash"

# Process isolation
echo -e "\n6. Process namespace view:"
echo "Host PIDs:"
ps aux | head -5

echo -e "\nNamespace PIDs (limited view):"
sudo ip netns exec demo ps aux | head -5

EOF

chmod +x netns-basics.sh
./netns-basics.sh
```

### 1.3 Activating Loopback Interface

```bash
# Create namespace and configure loopback
cat > setup-loopback.sh << 'EOF'
#!/bin/bash

NS=testns

# Cleanup
sudo ip netns del $NS 2>/dev/null

# Create namespace
sudo ip netns add $NS

echo "=== Loopback Interface ==="

# Check loopback before activation
echo "1. Loopback before activation:"
sudo ip netns exec $NS ip link show lo

# Try to ping localhost (will fail)
echo -e "\n2. Ping localhost before activation:"
sudo ip netns exec $NS ping -c 1 127.0.0.1 2>&1 || echo "Failed as expected"

# Bring up loopback
echo -e "\n3. Activating loopback..."
sudo ip netns exec $NS ip link set lo up

# Check loopback after activation
echo -e "\n4. Loopback after activation:"
sudo ip netns exec $NS ip link show lo

# Try ping again
echo -e "\n5. Ping localhost after activation:"
sudo ip netns exec $NS ping -c 2 127.0.0.1

# Cleanup
sudo ip netns del $NS

EOF

chmod +x setup-loopback.sh
./setup-loopback.sh
```

## Part 2: Connecting Namespaces with veth Pairs

### 2.1 Creating veth Pairs

```bash
# Create script to demonstrate veth pairs
cat > veth-demo.sh << 'EOF'
#!/bin/bash

echo "=== Virtual Ethernet (veth) Pairs ==="

# Cleanup
sudo ip netns del ns1 2>/dev/null
sudo ip netns del ns2 2>/dev/null
sudo ip link del veth0 2>/dev/null

# Create namespaces
echo "1. Creating namespaces..."
sudo ip netns add ns1
sudo ip netns add ns2

# Create veth pair
echo -e "\n2. Creating veth pair..."
sudo ip link add veth0 type veth peer name veth1

# Show veth devices
echo -e "\n3. veth devices (both in default namespace):"
ip link show type veth

# Move veth ends to namespaces
echo -e "\n4. Moving veth ends to namespaces..."
sudo ip link set veth0 netns ns1
sudo ip link set veth1 netns ns2

# Verify devices moved
echo -e "\n5. Verify veth devices moved:"
echo "Host namespace:"
ip link show type veth
echo -e "\nNamespace ns1:"
sudo ip netns exec ns1 ip link show
echo -e "\nNamespace ns2:"
sudo ip netns exec ns2 ip link show

# Configure IP addresses
echo -e "\n6. Configuring IP addresses..."
sudo ip netns exec ns1 ip addr add 10.0.0.1/24 dev veth0
sudo ip netns exec ns2 ip addr add 10.0.0.2/24 dev veth1

# Bring up interfaces
sudo ip netns exec ns1 ip link set veth0 up
sudo ip netns exec ns2 ip link set veth1 up
sudo ip netns exec ns1 ip link set lo up
sudo ip netns exec ns2 ip link set lo up

# Test connectivity
echo -e "\n7. Testing connectivity:"
echo "ns1 pinging ns2:"
sudo ip netns exec ns1 ping -c 3 10.0.0.2

echo -e "\nns2 pinging ns1:"
sudo ip netns exec ns2 ping -c 3 10.0.0.1

# Show routes
echo -e "\n8. Routing tables:"
echo "ns1:"
sudo ip netns exec ns1 ip route
echo -e "\nns2:"
sudo ip netns exec ns2 ip route

# Cleanup
echo -e "\n9. Cleaning up..."
sudo ip netns del ns1
sudo ip netns del ns2

EOF

chmod +x veth-demo.sh
./veth-demo.sh
```

### 2.2 Multi-Namespace Network

```bash
# Create complex namespace network
cat > multi-ns-network.sh << 'EOF'
#!/bin/bash

echo "=== Multi-Namespace Network ==="

# Cleanup function
cleanup() {
    for ns in client server router; do
        sudo ip netns del $ns 2>/dev/null
    done
    sudo ip link del br0 2>/dev/null
}

cleanup

# Create namespaces
echo "1. Creating namespaces: client, router, server"
sudo ip netns add client
sudo ip netns add router
sudo ip netns add server

# Create veth pairs
echo -e "\n2. Creating veth pairs..."
sudo ip link add veth-c type veth peer name veth-c-br
sudo ip link add veth-s type veth peer name veth-s-br

# Create bridge in router namespace
echo -e "\n3. Creating bridge in router namespace..."
sudo ip netns exec router ip link add br0 type bridge

# Move interfaces to namespaces
echo -e "\n4. Moving interfaces..."
sudo ip link set veth-c netns client
sudo ip link set veth-s netns server
sudo ip link set veth-c-br netns router
sudo ip link set veth-s-br netns router

# Attach veth to bridge
sudo ip netns exec router ip link set veth-c-br master br0
sudo ip netns exec router ip link set veth-s-br master br0

# Configure IP addresses
echo -e "\n5. Configuring IP addresses..."
sudo ip netns exec client ip addr add 192.168.100.10/24 dev veth-c
sudo ip netns exec server ip addr add 192.168.100.20/24 dev veth-s
sudo ip netns exec router ip addr add 192.168.100.1/24 dev br0

# Bring up all interfaces
echo -e "\n6. Bringing up interfaces..."
sudo ip netns exec client ip link set lo up
sudo ip netns exec client ip link set veth-c up
sudo ip netns exec server ip link set lo up
sudo ip netns exec server ip link set veth-s up
sudo ip netns exec router ip link set lo up
sudo ip netns exec router ip link set veth-c-br up
sudo ip netns exec router ip link set veth-s-br up
sudo ip netns exec router ip link set br0 up

# Add default routes
sudo ip netns exec client ip route add default via 192.168.100.1
sudo ip netns exec server ip route add default via 192.168.100.1

# Test connectivity
echo -e "\n7. Testing connectivity:"
echo "Client -> Server:"
sudo ip netns exec client ping -c 2 192.168.100.20

echo -e "\nServer -> Client:"
sudo ip netns exec server ping -c 2 192.168.100.10

# Show network topology
echo -e "\n8. Network Topology:"
echo "Client (192.168.100.10) <-> Router/Bridge (192.168.100.1) <-> Server (192.168.100.20)"

# Cleanup
trap cleanup EXIT

EOF

chmod +x multi-ns-network.sh
./multi-ns-network.sh
```

### 2.3 Namespace Communication Monitoring

```bash
# Create monitoring script
cat > monitor-ns.sh << 'EOF'
#!/bin/bash

NS=$1

if [ -z "$NS" ]; then
    echo "Usage: $0 <namespace>"
    exit 1
fi

echo "=== Monitoring Network Namespace: $NS ==="

# Check if namespace exists
if ! sudo ip netns list | grep -q "^$NS$"; then
    echo "Namespace $NS does not exist"
    exit 1
fi

# Show all interfaces
echo "1. Network Interfaces:"
sudo ip netns exec $NS ip -c addr show

# Show routing table
echo -e "\n2. Routing Table:"
sudo ip netns exec $NS ip route show

# Show ARP table
echo -e "\n3. ARP Table:"
sudo ip netns exec $NS ip neigh show

# Show network statistics
echo -e "\n4. Network Statistics:"
sudo ip netns exec $NS ip -s link

# Show listening sockets
echo -e "\n5. Listening Sockets:"
sudo ip netns exec $NS ss -tlnp

# Show all connections
echo -e "\n6. All Connections:"
sudo ip netns exec $NS ss -tanp

EOF

chmod +x monitor-ns.sh
```

## Part 3: Network Namespace Routing and NAT

### 3.1 Setting Up NAT for Namespace

```bash
# Create NAT setup for namespace
cat > netns-nat.sh << 'EOF'
#!/bin/bash

set -e

echo "=== Network Namespace with NAT ==="

# Cleanup function
cleanup() {
    sudo ip netns del private 2>/dev/null || true
    sudo ip link del veth-priv 2>/dev/null || true
    sudo iptables -t nat -D POSTROUTING -s 10.200.1.0/24 -o eth0 -j MASQUERADE 2>/dev/null || true
    sudo sysctl -w net.ipv4.ip_forward=0 >/dev/null
}

cleanup

# Create namespace
echo "1. Creating private namespace..."
sudo ip netns add private

# Create veth pair
echo -e "\n2. Creating veth pair..."
sudo ip link add veth-priv type veth peer name veth-host

# Move one end to namespace
sudo ip link set veth-priv netns private

# Configure host side
echo -e "\n3. Configuring host interface..."
sudo ip addr add 10.200.1.1/24 dev veth-host
sudo ip link set veth-host up

# Configure namespace side
echo -e "\n4. Configuring namespace interface..."
sudo ip netns exec private ip addr add 10.200.1.2/24 dev veth-priv
sudo ip netns exec private ip link set veth-priv up
sudo ip netns exec private ip link set lo up

# Add default route in namespace
sudo ip netns exec private ip route add default via 10.200.1.1

# Enable IP forwarding
echo -e "\n5. Enabling IP forwarding..."
sudo sysctl -w net.ipv4.ip_forward=1

# Add NAT rule (use your actual interface name)
echo -e "\n6. Adding NAT rule..."
INTERNET_IF=$(ip route | grep default | awk '{print $5}' | head -n1)
echo "Internet interface: $INTERNET_IF"
sudo iptables -t nat -A POSTROUTING -s 10.200.1.0/24 -o $INTERNET_IF -j MASQUERADE

# Test connectivity
echo -e "\n7. Testing external connectivity from namespace:"
sudo ip netns exec private ping -c 2 8.8.8.8 || echo "No internet connectivity"

# Test DNS resolution
echo -e "\n8. Testing DNS (add nameserver if needed):"
echo "nameserver 8.8.8.8" | sudo ip netns exec private tee /etc/resolv.conf >/dev/null
sudo ip netns exec private ping -c 2 google.com || echo "DNS not configured"

echo -e "\n9. Setup complete. Namespace 'private' has internet access."
echo "Enter namespace with: sudo ip netns exec private bash"

trap cleanup EXIT

# Keep script running
read -p "Press Enter to cleanup..."

EOF

chmod +x netns-nat.sh
```

### 3.2 Inter-Namespace Routing

```bash
# Create multi-subnet routing setup
cat > netns-routing.sh << 'EOF'
#!/bin/bash

echo "=== Inter-Namespace Routing ==="

# Cleanup
cleanup() {
    for ns in net1 net2 router; do
        sudo ip netns del $ns 2>/dev/null
    done
}

cleanup

# Create namespaces
echo "1. Creating namespaces: net1, net2, router"
sudo ip netns add net1
sudo ip netns add net2
sudo ip netns add router

# Create veth pairs
echo -e "\n2. Creating veth pairs..."
sudo ip link add veth1 type veth peer name veth1-r
sudo ip link add veth2 type veth peer name veth2-r

# Move interfaces
sudo ip link set veth1 netns net1
sudo ip link set veth1-r netns router
sudo ip link set veth2 netns net2
sudo ip link set veth2-r netns router

# Configure net1
echo -e "\n3. Configuring net1 (10.1.1.0/24)..."
sudo ip netns exec net1 ip addr add 10.1.1.10/24 dev veth1
sudo ip netns exec net1 ip link set veth1 up
sudo ip netns exec net1 ip link set lo up
sudo ip netns exec net1 ip route add default via 10.1.1.1

# Configure net2
echo -e "\n4. Configuring net2 (10.1.2.0/24)..."
sudo ip netns exec net2 ip addr add 10.1.2.10/24 dev veth2
sudo ip netns exec net2 ip link set veth2 up
sudo ip netns exec net2 ip link set lo up
sudo ip netns exec net2 ip route add default via 10.1.2.1

# Configure router
echo -e "\n5. Configuring router..."
sudo ip netns exec router ip addr add 10.1.1.1/24 dev veth1-r
sudo ip netns exec router ip addr add 10.1.2.1/24 dev veth2-r
sudo ip netns exec router ip link set veth1-r up
sudo ip netns exec router ip link set veth2-r up
sudo ip netns exec router ip link set lo up

# Enable forwarding in router
sudo ip netns exec router sysctl -w net.ipv4.ip_forward=1

# Test routing
echo -e "\n6. Testing inter-namespace routing:"
echo "net1 (10.1.1.10) -> net2 (10.1.2.10):"
sudo ip netns exec net1 ping -c 3 10.1.2.10

echo -e "\nnet2 (10.1.2.10) -> net1 (10.1.1.10):"
sudo ip netns exec net2 ping -c 3 10.1.1.10

# Show routing tables
echo -e "\n7. Routing tables:"
echo "net1:"
sudo ip netns exec net1 ip route
echo -e "\nnet2:"
sudo ip netns exec net2 ip route
echo -e "\nrouter:"
sudo ip netns exec router ip route

trap cleanup EXIT

EOF

chmod +x netns-routing.sh
./netns-routing.sh
```

## Part 4: Container-Like Networking

### 4.1 Simulating Container Networking

```bash
# Create container-like network setup
cat > container-network.sh << 'EOF'
#!/bin/bash

echo "=== Container-Like Network Setup ==="

# Cleanup
cleanup() {
    for i in {1..3}; do
        sudo ip netns del container$i 2>/dev/null
    done
    sudo ip link del docker0 2>/dev/null
    sudo iptables -t nat -D POSTROUTING -s 172.17.0.0/16 ! -o docker0 -j MASQUERADE 2>/dev/null
}

cleanup

# Create bridge (like docker0)
echo "1. Creating bridge 'docker0'..."
sudo ip link add docker0 type bridge
sudo ip addr add 172.17.0.1/16 dev docker0
sudo ip link set docker0 up

# Create three "containers"
echo -e "\n2. Creating container namespaces..."
for i in {1..3}; do
    # Create namespace
    sudo ip netns add container$i
    
    # Create veth pair
    sudo ip link add veth$i type veth peer name veth${i}-br
    
    # Move one end to namespace
    sudo ip link set veth$i netns container$i
    
    # Attach other end to bridge
    sudo ip link set veth${i}-br master docker0
    sudo ip link set veth${i}-br up
    
    # Configure namespace
    sudo ip netns exec container$i ip link set lo up
    sudo ip netns exec container$i ip addr add 172.17.0.$((10+i))/16 dev veth$i
    sudo ip netns exec container$i ip link set veth$i up
    sudo ip netns exec container$i ip route add default via 172.17.0.1
    
    echo "Created container$i with IP 172.17.0.$((10+i))"
done

# Enable forwarding
echo -e "\n3. Enabling IP forwarding..."
sudo sysctl -w net.ipv4.ip_forward=1

# Add NAT rule
INTERNET_IF=$(ip route | grep default | awk '{print $5}' | head -n1)
echo -e "\n4. Adding NAT for containers (interface: $INTERNET_IF)..."
sudo iptables -t nat -A POSTROUTING -s 172.17.0.0/16 ! -o docker0 -j MASQUERADE

# Test inter-container communication
echo -e "\n5. Testing inter-container communication:"
echo "container1 -> container2:"
sudo ip netns exec container1 ping -c 2 172.17.0.12

echo -e "\ncontainer2 -> container3:"
sudo ip netns exec container2 ping -c 2 172.17.0.13

# Test external connectivity
echo -e "\n6. Testing external connectivity:"
sudo ip netns exec container1 ping -c 2 8.8.8.8 || echo "No internet access"

# Show network details
echo -e "\n7. Network topology:"
echo "Bridge docker0: 172.17.0.1/16"
echo "├── container1: 172.17.0.11/16"
echo "├── container2: 172.17.0.12/16"
echo "└── container3: 172.17.0.13/16"

echo -e "\n8. Bridge details:"
sudo ip link show master docker0

trap cleanup EXIT

EOF

chmod +x container-network.sh
./container-network.sh
```

### 4.2 Port Mapping (Like Docker -p)

```bash
# Create port mapping setup
cat > port-mapping.sh << 'EOF'
#!/bin/bash

echo "=== Port Mapping for Namespace ==="

# Cleanup
cleanup() {
    sudo ip netns del webserver 2>/dev/null
    sudo ip link del veth-web 2>/dev/null
    sudo iptables -t nat -D PREROUTING -p tcp --dport 8080 -j DNAT --to-destination 172.18.0.2:80 2>/dev/null
    sudo iptables -t nat -D POSTROUTING -s 172.18.0.0/16 -j MASQUERADE 2>/dev/null
}

cleanup

# Create namespace
echo "1. Creating webserver namespace..."
sudo ip netns add webserver

# Create veth pair
sudo ip link add veth-web type veth peer name veth-web-br

# Configure host side
sudo ip addr add 172.18.0.1/16 dev veth-web-br
sudo ip link set veth-web-br up

# Move and configure namespace side
sudo ip link set veth-web netns webserver
sudo ip netns exec webserver ip addr add 172.18.0.2/16 dev veth-web
sudo ip netns exec webserver ip link set veth-web up
sudo ip netns exec webserver ip link set lo up
sudo ip netns exec webserver ip route add default via 172.18.0.1

# Enable forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# Add NAT rules
echo -e "\n2. Adding port mapping (host:8080 -> namespace:80)..."
sudo iptables -t nat -A PREROUTING -p tcp --dport 8080 -j DNAT --to-destination 172.18.0.2:80
sudo iptables -t nat -A POSTROUTING -s 172.18.0.0/16 -j MASQUERADE

# Start simple web server in namespace
echo -e "\n3. Starting web server in namespace..."
sudo ip netns exec webserver python3 -m http.server 80 &
WEB_PID=$!

sleep 2

# Test from host
echo -e "\n4. Testing port mapping:"
echo "Accessing http://localhost:8080"
curl -s http://localhost:8080 | head -5 || echo "Web server not accessible"

# Show iptables rules
echo -e "\n5. NAT rules:"
sudo iptables -t nat -L -n -v | grep "172.18.0.2"

# Cleanup function will kill server
trap "kill $WEB_PID 2>/dev/null; cleanup" EXIT

echo -e "\nWeb server running. Access via http://localhost:8080"
read -p "Press Enter to cleanup..."

EOF

chmod +x port-mapping.sh
```

## Part 5: Advanced Namespace Techniques

### 5.1 Persistent Namespaces

```bash
# Create persistent namespace management
cat > persistent-ns.sh << 'EOF'
#!/bin/bash

# Create persistent namespace (survives script exit)
create_persistent() {
    local NAME=$1
    local IP=$2
    
    echo "Creating persistent namespace: $NAME"
    
    # Create namespace
    sudo ip netns add $NAME
    
    # Create veth pair
    sudo ip link add veth-$NAME type veth peer name veth-$NAME-host
    
    # Move to namespace
    sudo ip link set veth-$NAME netns $NAME
    
    # Configure
    sudo ip netns exec $NAME ip addr add $IP dev veth-$NAME
    sudo ip netns exec $NAME ip link set veth-$NAME up
    sudo ip netns exec $NAME ip link set lo up
    
    # Configure host side
    sudo ip addr add ${IP%/*}.254/24 dev veth-$NAME-host
    sudo ip link set veth-$NAME-host up
    
    echo "Namespace $NAME created with IP $IP"
}

# List persistent namespaces
list_namespaces() {
    echo "=== Network Namespaces ==="
    ip netns list
    
    echo -e "\n=== Namespace Details ==="
    for ns in $(ip netns list | awk '{print $1}'); do
        echo -e "\nNamespace: $ns"
        sudo ip netns exec $ns ip -br addr show
    done
}

# Delete persistent namespace
delete_namespace() {
    local NAME=$1
    echo "Deleting namespace: $NAME"
    sudo ip link del veth-$NAME-host 2>/dev/null || true
    sudo ip netns del $NAME
}

# Main
case "$1" in
    create)
        create_persistent "$2" "$3"
        ;;
    list)
        list_namespaces
        ;;
    delete)
        delete_namespace "$2"
        ;;
    *)
        echo "Usage: $0 {create|list|delete} [name] [ip]"
        echo "Examples:"
        echo "  $0 create test1 10.10.1.2/24"
        echo "  $0 list"
        echo "  $0 delete test1"
        exit 1
        ;;
esac

EOF

chmod +x persistent-ns.sh

echo "Usage examples:"
echo "  ./persistent-ns.sh create app1 10.10.1.2/24"
echo "  ./persistent-ns.sh list"
echo "  ./persistent-ns.sh delete app1"
```

### 5.2 Network Namespace with systemd Service

```bash
# Create systemd service for namespace
cat > netns-service.sh << 'EOF'
#!/bin/bash

# Create systemd service file
create_service() {
    local NS_NAME=myapp
    
    cat | sudo tee /etc/systemd/system/netns-$NS_NAME.service << SERVICE
[Unit]
Description=Network Namespace for $NS_NAME
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/bin/setup-netns-$NS_NAME.sh start
ExecStop=/usr/local/bin/setup-netns-$NS_NAME.sh stop

[Install]
WantedBy=multi-user.target
SERVICE

    # Create setup script
    cat | sudo tee /usr/local/bin/setup-netns-$NS_NAME.sh << SCRIPT
#!/bin/bash

start() {
    # Create namespace
    ip netns add $NS_NAME
    
    # Create veth pair
    ip link add veth-$NS_NAME type veth peer name veth-$NS_NAME-host
    
    # Configure
    ip link set veth-$NS_NAME netns $NS_NAME
    ip netns exec $NS_NAME ip addr add 10.100.1.2/24 dev veth-$NS_NAME
    ip netns exec $NS_NAME ip link set veth-$NS_NAME up
    ip netns exec $NS_NAME ip link set lo up
    ip netns exec $NS_NAME ip route add default via 10.100.1.1
    
    # Host side
    ip addr add 10.100.1.1/24 dev veth-$NS_NAME-host
    ip link set veth-$NS_NAME-host up
    
    # NAT
    sysctl -w net.ipv4.ip_forward=1
    iptables -t nat -A POSTROUTING -s 10.100.1.0/24 -j MASQUERADE
}

stop() {
    ip netns del $NS_NAME 2>/dev/null || true
    ip link del veth-$NS_NAME-host 2>/dev/null || true
    iptables -t nat -D POSTROUTING -s 10.100.1.0/24 -j MASQUERADE 2>/dev/null || true
}

case "\$1" in
    start)
        start
        ;;
    stop)
        stop
        ;;
esac
SCRIPT

    sudo chmod +x /usr/local/bin/setup-netns-$NS_NAME.sh
    
    echo "Service created. Enable with:"
    echo "  sudo systemctl enable netns-$NS_NAME"
    echo "  sudo systemctl start netns-$NS_NAME"
}

create_service

EOF

chmod +x netns-service.sh
```

## Challenge Exercises

### Challenge 1: Multi-Tier Application Network

Create a three-tier application network using namespaces:

**Task:**
1. Create web, app, and database namespaces
2. Connect them with appropriate isolation
3. Web tier should have internet access
4. Database should be accessible only from app tier
5. Implement port mapping for web tier

<details>
<summary>Solution</summary>

```bash
#!/bin/bash

# Create namespaces
sudo ip netns add web
sudo ip netns add app
sudo ip netns add db

# Create bridge for app tier
sudo ip link add br-app type bridge
sudo ip addr add 10.20.0.1/24 dev br-app
sudo ip link set br-app up

# Connect web to bridge
sudo ip link add veth-web type veth peer name veth-web-br
sudo ip link set veth-web netns web
sudo ip link set veth-web-br master br-app
sudo ip link set veth-web-br up
sudo ip netns exec web ip addr add 10.20.0.10/24 dev veth-web
sudo ip netns exec web ip link set veth-web up
sudo ip netns exec web ip link set lo up
sudo ip netns exec web ip route add default via 10.20.0.1

# Connect app to bridge
sudo ip link add veth-app type veth peer name veth-app-br
sudo ip link set veth-app netns app
sudo ip link set veth-app-br master br-app
sudo ip link set veth-app-br up
sudo ip netns exec app ip addr add 10.20.0.20/24 dev veth-app
sudo ip netns exec app ip link set veth-app up
sudo ip netns exec app ip link set lo up
sudo ip netns exec app ip route add default via 10.20.0.1

# Create private network for database
sudo ip link add veth-db type veth peer name veth-db-app
sudo ip link set veth-db netns db
sudo ip link set veth-db-app netns app
sudo ip netns exec db ip addr add 10.30.0.2/24 dev veth-db
sudo ip netns exec db ip link set veth-db up
sudo ip netns exec db ip link set lo up
sudo ip netns exec app ip addr add 10.30.0.1/24 dev veth-db-app
sudo ip netns exec app ip link set veth-db-app up

# Enable forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# NAT for internet access
INET=$(ip route | grep default | awk '{print $5}' | head -n1)
sudo iptables -t nat -A POSTROUTING -s 10.20.0.0/24 -o $INET -j MASQUERADE

# Port mapping for web tier (8080 -> web:80)
sudo iptables -t nat -A PREROUTING -p tcp --dport 8080 -j DNAT --to-destination 10.20.0.10:80
sudo iptables -A FORWARD -p tcp -d 10.20.0.10 --dport 80 -j ACCEPT

echo "Multi-tier network created:"
echo "Web: 10.20.0.10 (accessible via host:8080)"
echo "App: 10.20.0.20"
echo "DB: 10.30.0.2 (accessible only from app)"
```
</details>

### Challenge 2: Network Namespace Snapshot

Create a tool to snapshot and restore namespace configurations:

**Task:**
1. Save namespace network configuration
2. Export routing rules
3. Save iptables rules
4. Create restore script
5. Handle multiple namespaces

<details>
<summary>Hint</summary>

Use `ip netns exec` with `ip addr save`, `ip route save`, and `iptables-save`. Store in structured format and create corresponding restore commands.
</details>

### Challenge 3: Container Network Simulation

Build a complete container network simulation:

**Task:**
1. Create bridge-based network (docker0-like)
2. Implement IPAM (IP address management)
3. Add DNS for container name resolution
4. Implement port publishing
5. Add network policies (firewall between containers)

<details>
<summary>Hint</summary>

Use bridge, dnsmasq for DNS/DHCP, iptables for policies, maintain state file for IP allocations, create wrapper scripts for container management.
</details>

## Verification Checklist

Before completing this lab, verify you can:

- [ ] Create and delete network namespaces
- [ ] Execute commands in namespaces
- [ ] Create and configure veth pairs
- [ ] Connect multiple namespaces
- [ ] Configure routing between namespaces
- [ ] Implement NAT for namespaces
- [ ] Create bridge-based networks
- [ ] Simulate container networking
- [ ] Implement port mapping
- [ ] Make namespaces persistent

## Quick Reference

```bash
# Namespace Management
ip netns list                                    # List namespaces
ip netns add NAME                                # Create namespace
ip netns del NAME                                # Delete namespace
ip netns exec NAME COMMAND                       # Execute in namespace

# veth Pairs
ip link add veth0 type veth peer name veth1     # Create veth pair
ip link set veth0 netns NS                       # Move to namespace

# Common Configuration
ip netns exec NS ip link set lo up              # Activate loopback
ip netns exec NS ip addr add IP dev DEV         # Add IP address
ip netns exec NS ip route add default via GW    # Add default route

# Monitoring
ip netns exec NS ip addr show                    # Show interfaces
ip netns exec NS ip route                        # Show routes
ip netns exec NS ss -tlnp                        # Show listening ports

# Persistence
ls /var/run/netns/                               # Namespace files
ip netns identify PID                            # Find namespace of process
```

## Cleanup

```bash
# Delete all created namespaces
for ns in $(ip netns list | awk '{print $1}'); do
    sudo ip netns del $ns
done

# Remove scripts
rm -f netns-basics.sh setup-loopback.sh veth-demo.sh
rm -f multi-ns-network.sh monitor-ns.sh
rm -f netns-nat.sh netns-routing.sh
rm -f container-network.sh port-mapping.sh
rm -f persistent-ns.sh netns-service.sh

# Reset iptables (if needed)
sudo iptables -t nat -F
sudo iptables -F

# Disable forwarding
sudo sysctl -w net.ipv4.ip_forward=0
```

## Additional Resources

- `ip netns help`
- Network Namespaces: `man ip-netns`
- Container networking documentation
- Linux network namespaces overview

---

**Next Lab:** [Lab 05: SDN Concepts](lab05-sdn-concepts.md)
