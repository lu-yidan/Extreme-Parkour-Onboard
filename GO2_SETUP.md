# Go2 环境配置指南

本文档说明如何在 Unitree Go2 机器人上配置运行 Extreme Parkour 项目所需的环境。

## 系统要求

- **操作系统**: Ubuntu (建议 20.04 或 22.04)
- **Python**: 3.8 或更高版本
- **ROS 2**: Foxy (Ubuntu 20.04) 或 Humble (Ubuntu 22.04)
- **硬件**: Intel RealSense D435i 深度相机

## 环境配置步骤

### 1. 安装 ROS 2

#### Ubuntu 20.04 (ROS 2 Foxy)
```bash
sudo apt update
sudo apt install software-properties-common
sudo add-apt-repository universe
sudo apt update && sudo apt install curl -y
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.asc | sudo apt-key add -
sudo add-apt-repository "deb [arch=$(dpkg --print-architecture)] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main"
sudo apt update
sudo apt install ros-foxy-desktop python3-argcomplete -y
```

#### Ubuntu 22.04 (ROS 2 Humble)
```bash
sudo apt update
sudo apt install software-properties-common
sudo add-apt-repository universe
sudo apt update && sudo apt install curl -y
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.asc | sudo apt-key add -
sudo add-apt-repository "deb [arch=$(dpkg --print-architecture)] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main"
sudo apt update
sudo apt install ros-humble-desktop python3-argcomplete -y
```

#### 配置 ROS 2 环境
```bash
# 添加到 ~/.bashrc 或 ~/.zshrc
echo "source /opt/ros/foxy/setup.bash" >> ~/.bashrc  # Foxy
# 或
echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc  # Humble
source ~/.bashrc
```

### 2. 安装 Unitree SDK (ROS 2)

```bash
# 克隆 Unitree Go2 SDK
cd ~
git clone https://github.com/unitreerobotics/unitree_ros2_real.git
cd unitree_ros2_real

# 安装依赖
sudo apt install -y \
    libboost-system-dev \
    libboost-filesystem-dev \
    libboost-thread-dev \
    libboost-chrono-dev \
    libboost-date-time-dev \
    libboost-atomic-dev \
    libboost-regex-dev \
    libasio-dev \
    libtinyxml2-dev

# 编译安装
mkdir -p ~/unitree_ros2_real/build
cd ~/unitree_ros2_real/build
cmake ..
make
sudo make install

# 设置环境变量
echo "export UNITREE_ROS2_REAL_PATH=~/unitree_ros2_real" >> ~/.bashrc
source ~/.bashrc
```

### 3. 安装 Python 依赖

#### 创建虚拟环境（推荐）
```bash
# 使用 conda (如果已安装)
conda create -n parkour_deploy python=3.8
conda activate parkour_deploy

# 或使用 venv
python3 -m venv ~/parkour_deploy_env
source ~/parkour_deploy_env/bin/activate
```

#### 安装 PyTorch
```bash
# 对于 Go2 的 ARM 架构 (aarch64)，需要安装 CPU 版本或从源码编译
# CPU 版本
pip3 install torch torchvision torchaudio

# 如果有 NVIDIA GPU (Jetson 等)，安装对应版本
# 例如 Jetson: pip3 install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118
```

#### 安装其他 Python 包
```bash
pip3 install \
    numpy \
    opencv-python \
    pyrealsense2 \
    ros2-numpy \
    rclpy \
    sensor-msgs \
    std-msgs
```

### 4. 安装 Intel RealSense SDK

```bash
# 添加 RealSense 仓库
sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-key F6E65AC044F34CF4
sudo sh -c 'echo "deb http://librealsense.intel.com/Debian/apt-repo $(lsb_release -cs) main" > /etc/apt/sources.list.d/realsense-public.list'
sudo apt update

# 安装 RealSense SDK
sudo apt install -y librealsense2-dkms librealsense2-utils librealsense2-dev librealsense2-dbg

# 安装 Python 绑定
pip3 install pyrealsense2
```

### 5. 安装项目依赖

```bash
# 克隆或复制项目到 Go2
cd ~
# 假设项目在 ~/Extreme-Parkour-Onboard

# 安装 rsl_rl 模块
cd ~/Extreme-Parkour-Onboard/rsl_rl
pip3 install -e .

# 注意：legged_gym 主要用于训练，部署时可能不需要完整安装
# 但如果代码中有引用，也需要安装
cd ~/Extreme-Parkour-Onboard
pip3 install -e .
```

### 6. 配置项目文件

```bash
# 确保 traced 目录存在并包含模型文件
cd ~/Extreme-Parkour-Onboard
ls traced/
# 应该看到: base_jit.pt, vision_weight.pt, config.json

# 确保 crc_module.so 在正确的位置
ls aarch64/crc_module.so  # Go2 使用 aarch64
# 或
ls x86/crc_module.so      # x86 架构
```

### 7. 验证安装

#### 测试 ROS 2
```bash
source /opt/ros/foxy/setup.bash  # 或 humble
ros2 --help
```

#### 测试 RealSense 相机
```bash
# 检查相机是否连接
rs-enumerate-devices

# 测试深度流
realsense-viewer
```

#### 测试 Python 环境
```bash
python3 -c "import rclpy; print('ROS 2 OK')"
python3 -c "import torch; print('PyTorch OK:', torch.__version__)"
python3 -c "import pyrealsense2 as rs; print('RealSense OK')"
python3 -c "import cv2; print('OpenCV OK:', cv2.__version__)"
```

#### 测试 Unitree SDK
```bash
# 检查 unitree_go 消息包
ros2 interface list | grep unitree
```

## 常见问题排查

### 1. RealSense 相机无法识别
```bash
# 检查 USB 连接
lsusb | grep Intel

# 检查内核模块
modinfo uvcvideo | grep version

# 重新加载模块
sudo modprobe uvcvideo
```

### 2. ROS 2 话题无法通信
```bash
# 检查 ROS 2 环境
echo $ROS_DISTRO

# 检查网络配置（多机通信时）
export ROS_DOMAIN_ID=0  # 确保所有节点使用相同的 domain ID
```

### 3. PyTorch 导入错误
```bash
# 检查架构匹配
python3 -c "import platform; print(platform.machine())"
# Go2 应该是 aarch64

# 如果使用 conda，确保环境激活
conda activate parkour_deploy
```

### 4. 权限问题
```bash
# 添加用户到 dialout 组（串口权限）
sudo usermod -a -G dialout $USER

# 重新登录或执行
newgrp dialout
```

## 快速验证脚本

创建测试脚本 `test_environment.py`:

```python
#!/usr/bin/env python3
import sys

def test_imports():
    try:
        import rclpy
        print("✓ ROS 2 (rclpy) OK")
    except ImportError as e:
        print(f"✗ ROS 2 (rclpy) FAILED: {e}")
        return False
    
    try:
        import torch
        print(f"✓ PyTorch OK: {torch.__version__}")
    except ImportError as e:
        print(f"✗ PyTorch FAILED: {e}")
        return False
    
    try:
        import pyrealsense2 as rs
        print("✓ RealSense OK")
    except ImportError as e:
        print(f"✗ RealSense FAILED: {e}")
        return False
    
    try:
        import cv2
        print(f"✓ OpenCV OK: {cv2.__version__}")
    except ImportError as e:
        print(f"✗ OpenCV FAILED: {e}")
        return False
    
    try:
        from unitree_go.msg import LowState
        print("✓ Unitree SDK OK")
    except ImportError as e:
        print(f"✗ Unitree SDK FAILED: {e}")
        return False
    
    try:
        from rsl_rl import modules
        print("✓ rsl_rl OK")
    except ImportError as e:
        print(f"✗ rsl_rl FAILED: {e}")
        return False
    
    return True

if __name__ == "__main__":
    if test_imports():
        print("\n✓ All dependencies OK! Ready to run.")
        sys.exit(0)
    else:
        print("\n✗ Some dependencies are missing. Please check installation.")
        sys.exit(1)
```

运行测试：
```bash
python3 test_environment.py
```

## 下一步

环境配置完成后，可以开始部署：

1. 启动视觉节点：
```bash
python3 visual_extreme_parkour.py --logdir traced
```

2. 启动控制节点（另一个终端）：
```bash
python3 run_extreme_parkour.py --logdir traced --mode parkour --nodryrun
```

## 注意事项

1. **Isaac Gym 不需要**: 部署环境不需要安装 Isaac Gym，它只用于训练
2. **GPU 支持**: Go2 通常使用 CPU 版本的 PyTorch，如果有 GPU（如 Jetson），需要安装对应版本
3. **网络配置**: 如果从远程主机控制，确保 ROS 2 网络配置正确
4. **实时性**: 确保系统有足够的计算资源，避免延迟影响控制性能

