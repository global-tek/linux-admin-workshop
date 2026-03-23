# Lab 04: USB Drivers and udev

## Objectives
- Understand USB driver architecture
- Implement USB device driver
- Handle USB data transfer
- Configure udev rules for USB devices
- Debug USB communication

## Prerequisites
- Completed Lab 01-03
- Root/sudo access
- USB device for testing

## Estimated Time
80 minutes

## Part 1: USB Subsystem Overview

### 1.1 USB Architecture

```bash
# Create study directory
mkdir -p ~/usb-lab
cd ~/usb-lab

# Explore USB devices
cat > explore-usb.sh << 'EOF'
#!/bin/bash

echo "=== USB Devices on System ==="
lsusb -v | head -50

echo -e "\n=== USB Device Tree ==="
lsusb -t

echo -e "\n=== USB sysfs entries ==="
ls -l /sys/bus/usb/devices/

echo -e "\n=== Sample USB device details ==="
for dev in /sys/bus/usb/devices/usb*; do
    if [ -f "$dev/manufacturer" ]; then
        echo "Device: $(basename $dev)"
        echo "  Manufacturer: $(cat $dev/manufacturer 2>/dev/null)"
        echo "  Product: $(cat $dev/product 2>/dev/null)"
        echo "  Speed: $(cat $dev/speed 2>/dev/null)"
    fi
done

EOF

chmod +x explore-usb.sh
./explore-usb.sh
```

### 1.2 USB Driver Structure

```bash
cat > usb-architecture.sh << 'EOF'
#!/bin/bash

cat << 'ARCH'
=== USB Driver Architecture ===

1. Application Layer
   ↓
2. Device Driver
   - probe() - called when device plugged
   - disconnect() - called when unplugged
   - suspend/resume
   ↓
3. USB Core
   - Device management
   - URB (USB Request Block) processing
   - Endpoint handling
   ↓
4. Host Controller Driver (HCD)
   - EHCI (USB 2.0)
   - XHCI (USB 3.0)
   - OHCI/UHCI (USB 1.1)
   ↓
5. USB Hardware

Key Structures:
- struct usb_driver: USB driver registration
- struct usb_device: Represents USB device
- struct usb_interface: Device interface
- struct urb: USB Request Block

ARCH

EOF

chmod +x usb-architecture.sh
./usb-architecture.sh
```

## Part 2: USB Driver Implementation

### 2.1 Simple USB Driver Skeleton

```bash
cat > simple_usb.c << 'EOF'
#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/usb.h>
#include <linux/slab.h>

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Simple USB Driver");
MODULE_AUTHOR("Lab");

#define VENDOR_ID  0x1234
#define PRODUCT_ID 0x5678

static struct usb_device_id usb_table[] = {
    { USB_DEVICE(VENDOR_ID, PRODUCT_ID) },
    { } /* Terminating entry */
};
MODULE_DEVICE_TABLE(usb, usb_table);

struct usb_simple {
    struct usb_device *udev;
    struct usb_interface *interface;
    unsigned char *bulk_in_buffer;
    size_t bulk_in_size;
    __u8 bulk_in_endpointAddr;
    __u8 bulk_out_endpointAddr;
};

static int usb_simple_probe(struct usb_interface *interface,
                            const struct usb_device_id *id) {
    struct usb_simple *dev;
    struct usb_endpoint_descriptor *endpoint;
    int i;
    
    dev = kzalloc(sizeof(*dev), GFP_KERNEL);
    if (!dev)
        return -ENOMEM;
    
    dev->udev = interface_to_usbdev(interface);
    dev->interface = interface;
    
    /* Find endpoints */
    for (i = 0; i < interface->cur_altsetting->desc.bNumEndpoints; i++) {
        endpoint = &interface->cur_altsetting->endpoint[i].desc;
        
        if (!dev->bulk_in_endpointAddr &&
            usb_endpoint_is_bulk_in(endpoint)) {
            dev->bulk_in_size = usb_endpoint_maxp(endpoint);
            dev->bulk_in_endpointAddr = endpoint->bEndpointAddress;
            dev->bulk_in_buffer = kmalloc(dev->bulk_in_size, GFP_KERNEL);
            if (!dev->bulk_in_buffer) {
                kfree(dev);
                return -ENOMEM;
            }
        }
        
        if (!dev->bulk_out_endpointAddr &&
            usb_endpoint_is_bulk_out(endpoint)) {
            dev->bulk_out_endpointAddr = endpoint->bEndpointAddress;
        }
    }
    
    if (!(dev->bulk_in_endpointAddr && dev->bulk_out_endpointAddr)) {
        kfree(dev->bulk_in_buffer);
        kfree(dev);
        return -ENODEV;
    }
    
    usb_set_intfdata(interface, dev);
    
    dev_info(&interface->dev, "USB device now attached\n");
    return 0;
}

static void usb_simple_disconnect(struct usb_interface *interface) {
    struct usb_simple *dev;
    
    dev = usb_get_intfdata(interface);
    usb_set_intfdata(interface, NULL);
    
    kfree(dev->bulk_in_buffer);
    kfree(dev);
    
    dev_info(&interface->dev, "USB device disconnected\n");
}

static struct usb_driver usb_simple_driver = {
    .name        = "simple_usb",
    .probe       = usb_simple_probe,
    .disconnect  = usb_simple_disconnect,
    .id_table    = usb_table,
};

module_usb_driver(usb_simple_driver);
EOF

# Create Makefile
cat > Makefile << 'EOF'
obj-m += simple_usb.o
KDIR := /lib/modules/$(shell uname -r)/build
all:
	make -C $(KDIR) M=$(PWD) modules
clean:
	make -C $(KDIR) M=$(PWD) clean
EOF
```

### 2.2 USB URB Operations

```bash
cat > usb_urb.c << 'EOF'
#include <linux/module.h>
#include <linux/usb.h>
#include <linux/slab.h>

MODULE_LICENSE("GPL");

static void urb_callback(struct urb *urb) {
    struct usb_device *udev = urb->dev;
    
    if (urb->status) {
        dev_err(&udev->dev, "URB failed: %d\n", urb->status);
        return;
    }
    
    dev_info(&udev->dev, "URB completed successfully, %d bytes\n",
             urb->actual_length);
}

static int usb_send_data(struct usb_device *udev, __u8 endpoint,
                          void *data, size_t size) {
    struct urb *urb;
    unsigned char *buf;
    int retval;
    
    urb = usb_alloc_urb(0, GFP_KERNEL);
    if (!urb)
        return -ENOMEM;
    
    buf = kmalloc(size, GFP_KERNEL);
    if (!buf) {
        usb_free_urb(urb);
        return -ENOMEM;
    }
    
    memcpy(buf, data, size);
    
    usb_fill_bulk_urb(urb, udev,
                      usb_sndbulkpipe(udev, endpoint),
                      buf, size, urb_callback, NULL);
    
    retval = usb_submit_urb(urb, GFP_KERNEL);
    if (retval) {
        kfree(buf);
        usb_free_urb(urb);
    }
    
    return retval;
}

static int usb_receive_data(struct usb_device *udev, __u8 endpoint,
                             void *data, size_t size) {
    int retval;
    
    retval = usb_bulk_msg(udev,
                          usb_rcvbulkpipe(udev, endpoint),
                          data, size, NULL, 5000);
    
    return retval;
}
EOF
```

## Part 3: udev Rules for USB

### 3.1 Creating udev Rules

```bash
cat > setup-udev.sh << 'EOF'
#!/bin/bash

echo "=== Creating udev rules for USB devices ==="

# Create udev rule for specific USB device
cat > 99-usb-device.rules << 'RULES'
# Match USB device by vendor and product ID
SUBSYSTEM=="usb", ATTRS{idVendor}=="1234", ATTRS{idProduct}=="5678", \
    MODE="0666", GROUP="plugdev"

# Match USB serial device
SUBSYSTEM=="tty", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6001", \
    SYMLINK+="ttyUSB_custom", MODE="0666"

# Run script on USB device plugin
ACTION=="add", SUBSYSTEM=="usb", ATTRS{idVendor}=="1234", \
    RUN+="/usr/local/bin/usb-notify.sh"

# Set permissions for USB storage
SUBSYSTEM=="block", ATTRS{idVendor}=="1234", MODE="0666"
RULES

echo "udev rules created"
echo "Copy to /etc/udev/rules.d/:"
echo "  sudo cp 99-usb-device.rules /etc/udev/rules.d/"
echo "  sudo udevadm control --reload-rules"

EOF

chmod +x setup-udev.sh
./setup-udev.sh
```

### 3.2 Testing udev Rules

```bash
cat > test-udev.sh << 'EOF'
#!/bin/bash

echo "=== Monitor udev events ==="
echo "Plug/unplug USB device and watch events..."

sudo udevadm monitor --environment --udev &
MONITOR_PID=$!

sleep 5

echo -e "\n=== Test udev rules ==="
sudo udevadm test /sys/class/usb_device/* 2>&1 | grep -A5 "rules"

kill $MONITOR_PID 2>/dev/null

EOF

chmod +x test-udev.sh
```

## Part 4: USB Debugging

### 4.1 USB Monitor Tools

```bash
cat > usb-debug.sh << 'EOF'
#!/bin/bash

echo "=== USB Debugging Tools ==="

# Check usbmon module
if ! lsmod | grep -q usbmon; then
    echo "Loading usbmon module..."
    sudo modprobe usbmon
fi

echo -e "\n=== Available USB buses for monitoring ==="
ls -l /sys/kernel/debug/usb/usbmon/

echo -e "\n=== Capture USB traffic (10 seconds) ==="
echo "Starting capture on usbmon0 (all buses)..."

timeout 10 sudo cat /sys/kernel/debug/usb/usbmon/0u | head -20

echo -e "\n=== Use tshark for detailed capture ==="
echo "Command: sudo tshark -i usbmon0 -w usb-capture.pcap"

EOF

chmod +x usb-debug.sh
```

### 4.2 USB Device Information

```bash
cat > usb-info.sh << 'EOF'
#!/bin/bash

DEVICE=${1:-1-1}

echo "=== USB Device Information: $DEVICE ==="

SYSPATH="/sys/bus/usb/devices/$DEVICE"

if [ -d "$SYSPATH" ]; then
    echo "Manufacturer: $(cat $SYSPATH/manufacturer 2>/dev/null || echo 'N/A')"
    echo "Product: $(cat $SYSPATH/product 2>/dev/null || echo 'N/A')"
    echo "Serial: $(cat $SYSPATH/serial 2>/dev/null || echo 'N/A')"
    echo "Speed: $(cat $SYSPATH/speed 2>/dev/null) Mbps"
    echo "VendorID: $(cat $SYSPATH/idVendor 2>/dev/null)"
    echo "ProductID: $(cat $SYSPATH/idProduct 2>/dev/null)"
    
    echo -e "\n=== Interfaces ==="
    for iface in $SYSPATH/*:*/; do
        if [ -d "$iface" ]; then
            echo "Interface: $(basename $iface)"
            echo "  Class: $(cat $iface/bInterfaceClass 2>/dev/null)"
        fi
    done
    
    echo -e "\n=== Endpoints ==="
    find $SYSPATH -name 'ep_*' -type d | while read ep; do
        echo "Endpoint: $(basename $ep)"
        echo "  Type: $(cat $ep/type 2>/dev/null)"
        echo "  Direction: $(cat $ep/direction 2>/dev/null)"
    done
else
    echo "Device not found. Available devices:"
    ls /sys/bus/usb/devices/
fi

EOF

chmod +x usb-info.sh
```

## Challenge Exercises

### Challenge 1: USB Serial Driver

Create USB serial device driver:

**Task:**
1. Handle USB-to-serial converter
2. Implement read/write operations
3. Configure baud rate
4. Test with minicom

<details>
<summary>Solution</summary>

```c
// Implement tty_operations
static const struct tty_operations serial_ops = {
    .open = usb_serial_open,
    .close = usb_serial_close,
    .write = usb_serial_write,
    .set_termios = usb_serial_set_termios,
};

// Register tty driver
tty_driver = alloc_tty_driver(1);
tty_driver->driver_name = "usb_serial";
tty_driver->name = "ttyUSB";
tty_driver->type = TTY_DRIVER_TYPE_SERIAL;
tty_set_operations(tty_driver, &serial_ops);
tty_register_driver(tty_driver);
```
</details>

### Challenge 2: USB Mass Storage Testing

Test USB mass storage:

**Task:**
1. Monitor USB storage plugin
2. Auto-mount with udev
3. Run benchmarks
4. Safe removal script

<details>
<summary>Solution</summary>

```bash
# udev rule
ACTION=="add", SUBSYSTEM=="block", ENV{ID_FS_TYPE}=="vfat", \
    RUN+="/usr/local/bin/automount.sh %k"

# automount.sh
#!/bin/bash
DEVICE=$1
mkdir -p /media/usb_$DEVICE
mount /dev/$DEVICE /media/usb_$DEVICE
```
</details>

### Challenge 3: USB Hotplug Notification

Implement notification system:

**Task:**
1. Detect USB device insertion
2. Send desktop notification
3. Log to syslog
4. Email notification for specific devices

<details>
<summary>Solution</summary>

```bash
# /usr/local/bin/usb-notify.sh
#!/bin/bash
VENDOR=$(cat /sys$DEVPATH/idVendor)
PRODUCT=$(cat /sys$DEVPATH/idProduct)

notify-send "USB Device" "Device $VENDOR:$PRODUCT connected"
logger "USB: $VENDOR:$PRODUCT connected"
```
</details>

## Verification Checklist

- [ ] Understand USB driver architecture
- [ ] Build USB kernel driver
- [ ] Handle probe/disconnect events
- [ ] Create udev rules for USB devices
- [ ] Monitor USB traffic
- [ ] Debug USB communication

## Quick Reference

```bash
# USB Commands
lsusb -v
lsusb -t
usb-devices

# udev
udevadm monitor
udevadm test DEVICE_PATH
udevadm control --reload-rules

# Debugging
sudo modprobe usbmon
cat /sys/kernel/debug/usb/usbmon/0u
sudo tshark -i usbmon0
```

## Cleanup

```bash
sudo rmmod simple_usb 2>/dev/null
cd ~/usb-lab && make clean
sudo rm /etc/udev/rules.d/99-usb-device.rules 2>/dev/null
sudo udevadm control --reload-rules
```

## Additional Resources

- Linux Device Drivers (Chapter 13)
- USB in a NutShell: https://www.beyondlogic.org/usbnutshell/
- Kernel Documentation: Documentation/usb/
- `man udev`

---

**Next Lab:** [Lab 05: Driver Debugging](lab05-driver-debugging.md)
