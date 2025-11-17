#!/bin/bash
# Go2 部署环境快速安装脚本
# 使用方法: bash install_go2.sh

set -e  # 遇到错误立即退出

echo "=========================================="
echo "Go2 Extreme Parkour 环境配置脚本"
echo "=========================================="

# 检测系统信息
OS_VERSION=$(lsb_release -rs 2>/dev/null || echo "unknown")
ARCH=$(uname -m)
echo "检测到系统: Ubuntu $OS_VERSION, 架构: $ARCH"

# 检查是否为 root
if [ "$EUID" -eq 0 ]; then 
   echo "请不要使用 root 用户运行此脚本"
   exit 1
fi

# 1. 安装 ROS 2
echo ""
echo "步骤 1/6: 安装 ROS 2..."
if [ "$OS_VERSION" == "20.04" ]; then
    ROS_DISTRO="foxy"
    echo "检测到 Ubuntu 20.04，将安装 ROS 2 Foxy"
elif [ "$OS_VERSION" == "22.04" ]; then
    ROS_DISTRO="humble"
    echo "检测到 Ubuntu 22.04，将安装 ROS 2 Humble"
else
    echo "警告: 未识别的 Ubuntu 版本，请手动安装 ROS 2"
    ROS_DISTRO=""
fi

if [ -n "$ROS_DISTRO" ]; then
    if ! command -v ros2 &> /dev/null; then
        echo "正在安装 ROS 2 $ROS_DISTRO..."
        sudo apt update
        sudo apt install -y software-properties-common
        sudo add-apt-repository universe -y
        sudo apt update && sudo apt install -y curl
        sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.asc | sudo apt-key add -
        sudo add-apt-repository "deb [arch=$(dpkg --print-architecture)] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main" -y
        sudo apt update
        sudo apt install -y ros-$ROS_DISTRO-desktop python3-argcomplete
        
        # 添加到 bashrc
        if ! grep -q "source /opt/ros/$ROS_DISTRO/setup.bash" ~/.bashrc; then
            echo "source /opt/ros/$ROS_DISTRO/setup.bash" >> ~/.bashrc
        fi
        source /opt/ros/$ROS_DISTRO/setup.bash
        echo "✓ ROS 2 $ROS_DISTRO 安装完成"
    else
        echo "✓ ROS 2 已安装"
    fi
else
    echo "请手动安装 ROS 2"
fi

# 2. 安装 RealSense SDK
echo ""
echo "步骤 2/6: 安装 Intel RealSense SDK..."
if ! dpkg -l | grep -q librealsense2; then
    echo "正在安装 RealSense SDK..."
    sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-key F6E65AC044F34CF4
    sudo sh -c 'echo "deb http://librealsense.intel.com/Debian/apt-repo $(lsb_release -cs) main" > /etc/apt/sources.list.d/realsense-public.list'
    sudo apt update
    sudo apt install -y librealsense2-dkms librealsense2-utils librealsense2-dev librealsense2-dbg
    echo "✓ RealSense SDK 安装完成"
else
    echo "✓ RealSense SDK 已安装"
fi

# 3. 安装系统依赖
echo ""
echo "步骤 3/6: 安装系统依赖..."
sudo apt update
sudo apt install -y \
    python3-pip \
    python3-venv \
    build-essential \
    cmake \
    libboost-system-dev \
    libboost-filesystem-dev \
    libboost-thread-dev \
    libboost-chrono-dev \
    libboost-date-time-dev \
    libboost-atomic-dev \
    libboost-regex-dev \
    libasio-dev \
    libtinyxml2-dev \
    git
echo "✓ 系统依赖安装完成"

# 4. 安装 Unitree SDK (如果不存在)
echo ""
echo "步骤 4/6: 检查 Unitree SDK..."
if [ ! -d "$HOME/unitree_ros2_real" ]; then
    echo "正在克隆 Unitree SDK..."
    cd ~
    git clone https://github.com/unitreerobotics/unitree_ros2_real.git || {
        echo "警告: Unitree SDK 克隆失败，请手动安装"
    }
    if [ -d "$HOME/unitree_ros2_real" ]; then
        cd ~/unitree_ros2_real
        mkdir -p build && cd build
        cmake .. && make && sudo make install
        echo "✓ Unitree SDK 安装完成"
    fi
else
    echo "✓ Unitree SDK 已存在"
fi

# 5. 创建 Python 虚拟环境
echo ""
echo "步骤 5/6: 配置 Python 环境..."
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV_DIR="$PROJECT_DIR/venv_go2"

if [ ! -d "$VENV_DIR" ]; then
    echo "创建虚拟环境..."
    python3 -m venv "$VENV_DIR"
fi

source "$VENV_DIR/bin/activate"
echo "✓ 虚拟环境已激活: $VENV_DIR"

# 6. 安装 Python 包
echo ""
echo "步骤 6/6: 安装 Python 依赖包..."

# 升级 pip
pip install --upgrade pip

# 安装 PyTorch (CPU 版本，适合 Go2)
if [ "$ARCH" == "aarch64" ]; then
    echo "检测到 ARM 架构，安装 CPU 版本的 PyTorch..."
    pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cpu
else
    echo "安装 PyTorch..."
    pip install torch torchvision torchaudio
fi

# 安装其他依赖
pip install \
    numpy \
    opencv-python \
    pyrealsense2 \
    ros2-numpy \
    rclpy \
    sensor-msgs \
    std-msgs

# 安装项目模块
echo "安装项目模块..."
cd "$PROJECT_DIR"
if [ -d "rsl_rl" ]; then
    pip install -e ./rsl_rl
    echo "✓ rsl_rl 安装完成"
fi

echo ""
echo "=========================================="
echo "安装完成！"
echo "=========================================="
echo ""
echo "下一步操作："
echo "1. 激活虚拟环境:"
echo "   source $VENV_DIR/bin/activate"
echo ""
echo "2. 确保 ROS 2 环境已加载:"
echo "   source /opt/ros/$ROS_DISTRO/setup.bash"
echo ""
echo "3. 测试环境:"
echo "   python3 test_environment.py"
echo ""
echo "4. 启动视觉节点:"
echo "   python3 visual_extreme_parkour.py --logdir traced"
echo ""
echo "5. 启动控制节点 (另一个终端):"
echo "   python3 run_extreme_parkour.py --logdir traced --mode parkour --nodryrun"
echo ""

