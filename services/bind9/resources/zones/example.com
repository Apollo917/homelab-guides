$ORIGIN example.com.
$TTL  5m

@     IN    SOA   ns.example.com. admin.example.com. (
                  2612082250      ; Serial Note: increment after each change
                  1h              ; Refresh
                  15m             ; Retry
                  3w              ; Expire
                  5m )            ; Negative Cache TTL
@ IN  NS  ns.example.com.
@ IN  A   192.168.88.100

; ===== Name servers

ns  IN  A 192.168.88.100

; ===== Hosts

; = Devices

pc-one  IN  A 192.168.88.2

; = Homelab

node-1  IN  A   192.168.88.100

; ===== Prometheus Exporters

node-exporter.exporters  IN  A  192.168.88.2     ; pc-one
node-exporter.exporters  IN  A  192.168.88.100   ; node-1

; ===== Fallback

; Route all unresolved hostnames to this IP address
* IN  A 192.168.88.100
