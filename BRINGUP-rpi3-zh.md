# 树莓派 3B 首次上电清单（SparkOS-Neuro-Symbolic）

你买的：树莓派 3B（二手，含 16G SD）、CH340 USB-TTL、读卡器。  
目标：先确认板子能启动、串口能出字，再验证 SparkOS 的 NS 接缝。

---

## 0. 还缺的东西

```text
5V / 2.5A 电源（Micro-USB，Pi 3B 不是 Type-C）
母对母杜邦线 3 根（TX/RX/GND）
可选：散热片、网线（不需要）
```

**不要用 CH340 给 Pi 供电。**

---

## 1. 先验板，不先刷 SparkOS

二手板先刷官方 Raspberry Pi OS Lite：

```text
1  用读卡器把 SD 格式化为 FAT32
2  Raspberry Pi Imager 选 Raspberry Pi OS Lite (64-bit)
3  写入、插卡、接 HDMI/键盘或串口
4  能登录 → 板子基本正常
5  记下：是否能联网、SD 是否可写、ACT 灯是否闪
```

**这一步能把“板子坏/电源不够/SD 坏”与 SparkOS 的问题分开。**

---

## 2. 串口接线（3.3V，别接 5V）

Pi 3B 的 GPIO 是 3.3V 逻辑。

```text
CH340 TXD  →  Pi GPIO15 (RXD, 物理 pin 10)
CH340 RXD  →  Pi GPIO14 (TXD, 物理 pin 8)
CH340 GND  →  Pi GND    (物理 pin 6)

CH340 电平跳线：选 3.3V
不要接 Pi 的 5V，也不要用 CH340 的 5V 给 Pi 供电
```

```text
上电前用万用表确认：
    CH340 的 VCC/TXD 对 GND 不超过 3.3V
    TX/RX 没有接反
```

---

## 3. 刷 SparkOS

在 PC 上：

```bash
cd SparkOS-Neuro-Symbolic-0.2.0
make BOARD=rpi3 all
./tools/prepare_sdcard.sh
```

产物：

```text
build/rpi3/sdcard.img
```

写入：

```text
Raspberry Pi Imager → Use custom → 选 sdcard.img
或 Linux: sudo dd if=build/rpi3/sdcard.img of=/dev/sdX bs=4M status=progress
```

如果脚本下载固件失败，手工把下面这些放到 SD 的 FAT32 根目录：

```text
bootcode.bin
start.elf
fixup.dat
kernel8.img          （build/rpi3/kernel8.img）
config.txt           （kernel/board/rpi3/config.txt）
overlays/disable-bt.dtbo
```

---

## 4. 串口终端

```text
波特率 115200
数据位 8
停止位 1
校验 None
流控 None
```

Windows：PuTTY / MobaXterm，选 CH340 的 COM 口。  
Linux：`screen /dev/ttyUSB0 115200` 或 `picocom -b 115200 /dev/ttyUSB0`。

---

## 5. 第一次上电应该看到

```text
SparkOS V2 [rpi3]
vectors ok
EL=1
cntfrq=...
svc test
sync exception
svc returned
timer ok
alloc pages at ...
S0 done
SparkOS-Neuro-Symbolic
NS GRID reached=1 steps=7 cells=6 open=4 closed=2 hyp=2 methods=0 retired=0
NS JUDGE A=2 U=6 GAP=6 CLOSED=2 REW=4
V2 JUDGE ...
S4-X REAFF=1 REFUSED=1 CYCLE=1 ...
V2 VAR cluster=6 ...
...
V2 done
```

**看到 `SparkOS V2 [rpi3]` 就说明固件、内核、UART 都通了。**

---

## 6. 没输出时按这个顺序查

```text
1  ACT 绿灯是否闪
    不闪 → 固件/启动文件问题，不是内核

2  TX/RX 是否接反
    对调 GPIO14/15 再试

3  GND 是否共地
    不共地一定乱码或无输出

4  波特率是否 115200
    错误波特率通常是乱码，不是全空

5  config.txt 是否在根目录
    arm_64bit=1
    kernel=kernel8.img
    enable_uart=1
    init_uart_clock=48000000
    gpu_mem=64

6  SD 是否是 FAT32，文件是否在根目录
    不是在 boot 分区子目录

7  电源是否足够
    电压不足会反复重启或卡住
```

---

## 7. 验证记录模板

```text
板子型号：
SD 卡：
电源：
CH340 电平：3.3V / 5V
接线：TX→GPIO15，RX→GPIO14，GND→GND

官方 OS 是否能启动：
SparkOS 是否能启动：
串口输出前 10 行：
NS GRID 行：
NS JUDGE 行：
异常现象：
```

---

## 8. 注意

```text
不要把 5V 接到 GPIO
不要带电插拔杜邦线
不要用 CH340 的 5V 给 Pi 供电
二手板先测官方 OS，再测 SparkOS
```

---

## 9. 测完以后

把串口日志保存成 `rpi3-serial.log`，发我。  
如果 `NS GRID` 行和 QEMU 不一致，以真机日志为准，改 `kernel/spark/ns.S` 或 `board/rpi3/board.inc`。
