# Raspberry Pi 3B 真机验证记录

日期：2026-12-16  
状态：**已在真机跑通**（第一次）

## 硬件

```text
板卡      Raspberry Pi 3 Model B V1.2
SoC       BCM2837 / Cortex-A53
串口      CH340 USB-TTL，3.3V，115200 8N1
接线      CH340 RX → Pi pin 8  (GPIO14 TXD)
          CH340 TX → Pi pin 10 (GPIO15 RXD)
          CH340 GND → Pi pin 9
风扇      红线 pin 4 (5V)，黑线 pin 6 (GND)
镜像      SparkOS-Neuro-Symbolic 0.2.2 rpi3 sdcard image
```

说明：CH340 模块丝印的 RX/TX 与线色在实际板子上需要以实测为准；本次实测中
紫线是能接收到 Pi 输出的那根。

## 串口日志

```text
SparkOS V2 [rpi3]
vectors ok
EL=1
cntfrq=19200000
svc test skipped on rpi3
timer ok
alloc pages at 626688
S0 done
SparkOS V2
SparkOS-Neuro-Symbolic
NS GRID reached=1 steps=7 cells=6 open=4 closed=2 hyp=2 methods=0 retired=0
NS JUDGE A=2 U=6 GAP=6 CLOSED=2 REW=4
V2 JUDGE A=3 N=0 U=8 GAP=8 CLOSED=3
S4-X REAFF=1 REFUSED=1 CYCLE=1 C=1 W=1 D=45,30 PRED=1/1 P1=1 P2=0
V2 LOOP ticks=8 reads=8 units=8 gaps=0 ACT=2
V2 VAR cluster=6 box=96,120 P2=4 P=1011 SPOR=1 EXP=1
V2 VALUE score=5 pick=1 first=1
V2 IDENT KEQ=1 KNE=0 IEQ=1 INE=0 CONFLICT=1
V2 DECIDE 1,3,2,2
V2 MERGE comps=3 after_neg=4 REF latest=2 stale=1 EXPLORE next=0,1,2
V2 CONFLICT hit=1 comps=4
V2 METHODS avail=2/3
V2 done
```

## 真机暴露、QEMU 没暴露的三个问题

```text
1  SCTLR_EL1.A / SA
   QEMU 允许非对齐访问，真机固件不允许
   boot.S 现在在最早阶段清零这两个位

2  v311 计数器对齐
   v311_reaffirmed 等是 .word，代码用 ldr x0 按 8 字节读
   真机 MMU 关闭时 RAM 是 Device 内存，4 字节对齐的 8 字节读取触发对齐异常
   现在这些计数器改成 .skip 8

3  SVC 自检
   QEMU 路径会正常返回；真机路径会进入 sync exception 循环
   rpi3 构建暂时跳过 SVC 自检，virt 构建保留
```

## 局限

```text
只验证了这一块 Pi 3B V1.2
没有验证 Pi 3B+ / Pi 4 / 其他 UART 适配器
SVC 自检在 rpi3 上仍然跳过
```

完整串口日志见 docs/rpi3-serial.log。
