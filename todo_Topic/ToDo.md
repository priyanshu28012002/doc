# ASSEMBLY PROGRAMING

[[Assembly Programming]]



# C++

cpu affinity

fifo
queue
maximize CPU L1/L2/L3 cache
SIMD


volatile keyword in C++.
math.pow(2,2);
2 x 2 ;


for (byte of bytes) for matrix

vornabilr

octree-allocation free 


point decomposition algoritham


ortho restification

vksemaphrose

# Ai

clanker https://en.wikipedia.org/wiki/Clanker
who to use it as the agent that moniter the CPU uses on the selective  program 

which i am developing 

# Math

# Software

# Compiler 

modld



rate table -> fog
msgs -> custom message
mavros -> audo pilot
guidance -> way point navigation

log arm 64 

vioi safety -> system No use spped aware slam deterministic (Safe landing)

camera -> X
firmware -> X
correction ->  
setup -> X
website -> X
analysite -> 
orbslam3 ->  with out GPS
fast track -> 
ros grpc bridge ->
gui -> 
drown sitl hil -> 
mavros bridge -> 


sudo nmcli device wifi connect "garudanav" password "garudanav01"
 

sudo nmcli connection modify "garudanav" \
  ipv4.addresses 192.168.10.70/24 \
  ipv4.gateway 192.168.10.1 \
  ipv4.dns "8.8.8.8 1.1.1.1" \
  ipv4.method manual \
  connection.autoconnect yes
 

lager range finder

10 25 30 id lidar hight 

A downward-facing laser rangefinder (time-of-flight LiDAR) [Highlight start]measures real-time height above ground level (AGL) during descent[Highlight end], giving much smoother and more accurate low-altitude readings than a barometer—especially near the ground or in GPS-denied areas.⁠

DIgital alivation model

map 

6 garudanav06 0.27 Stright_Drone  12345
drown sitl hil  

sudo nmap -sN 192.168.0.*

sudo nmap -sn 192.168.0.0/16
sudo nmap -sn 192.168.0.0/24
sudo apt install sshfs


 sudo systemctl status garudanav-
garudanav-bridge.service           garudanav-mavros.service           garudanav-stream-rates.service
garudanav-camera.service           garudanav-max-performance.service  garudanav-system.service

ros shared memeory IPC 

/etc/garudanav$ cat fastdds-large-image.xml 
<?xml version="1.0" encoding="UTF-8" ?>
<dds xmlns="http://www.eprosima.com">
  <profiles>
    <transport_descriptors>
      <transport_descriptor>
        <transport_id>large_image_shm</transport_id>
        <type>SHM</type>
        <segment_size>134217728</segment_size>
        <maxMessageSize>8388608</maxMessageSize>
      </transport_descriptor>
      <transport_descriptor>
        <transport_id>large_image_udp</transport_id>
        <type>UDPv4</type>
        <maxMessageSize>65500</maxMessageSize>
        <sendBufferSize>16777216</sendBufferSize>
        <receiveBufferSize>16777216</receiveBufferSize>
        <interfaceWhiteList>
          <address>127.0.0.1</address>
        </interfaceWhiteList>
      </transport_descriptor>
    </transport_descriptors>
    <participant profile_name="large_image_participant" is_default_profile="true">
      <rtps>
        <userTransports>
          <transport_id>large_image_shm</transport_id>
          <transport_id>large_image_udp</transport_id>
        </userTransports>
        <useBuiltinTransports>false</useBuiltinTransports>
      </rtps>
    </participant>
  </profiles>
</dds>
s

04

sudo systemctl status garudanav-

garudanav-bridge.service
garudanav-camera.service
garudanav-mavros.service
garudanav-stream-rates.service
garudanav-system.service

vio 
fast track  asfl gpu  1.7 ghz
orbslam3  eth cpu  0.8 GHZ 
vio mav (fake GPS)

sat 
canera + saterlite 
light glue 
super point feature exterction engine
super glue


calubur cam imu calibration ethnix  yocto
hardware watch dog
time slicing
same fun call 7ms 12ms
tuning alenverance 

cource correction
viomav

lloger 
brige
mavros
camera 
 
 
 make the ctrl + r to get the history of the command but linuted for unlimited we can go with 
 ctrl + f cpp Project 
 
 install -m 755 build/cm cmake_install.cmake  cmdlog               
sudo apt install -y fzf

hs() { local c; c=$(tac ~/.command_history.txt | awk '!seen[$0]++' | fzf --height 40% --reverse) && { history -s "$c"; printf '%s\n' "$c"; }; }



jetset pack 6.2.1

gn_setup
etc/garu

nix  yocto
hardware watch dog
time slicing
same fun call 7ms 12ms