# 1. BASE
FROM nvidia/cuda:12.6.1-devel-ubuntu24.04

RUN touch /var/mail/ubuntu && chown ubuntu /var/mail/ubuntu && userdel -r ubuntu

ENV DEBIAN_FRONTEND=noninteractive
ENV SHELL=/bin/bash

# 2. SYSTEM DEPENDENCIES
# We install 'cudnn9-cuda-12' explicitly to be 100% sure it's present
RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    git \
    wget \
    unzip \
    curl \
    gnupg2 \
    lsb-release \
    pkg-config \
    libgtk2.0-dev \
    libopenblas-dev \
    liblapack-dev \
    libx11-dev \
    libhdf5-dev \
    python3-pip \
    python3-venv \
    python3-numpy \
    software-properties-common \
    && rm -rf /var/lib/apt/lists/*

# Set Locale
RUN apt-get update && apt-get install -y locales && \
    locale-gen en_US en_US.UTF-8 && \
    update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
ENV LANG=en_US.UTF-8

# 3. ROS 2 JAZZY
RUN add-apt-repository universe && \
    curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/ros2.list > /dev/null && \
    apt-get update && apt-get install -y \
    ros-jazzy-desktop \
    python3-colcon-common-extensions \
    python3-rosdep \
    && rm -rf /var/lib/apt/lists/*
RUN rosdep init && rosdep update

# 4. MATH LIBS
RUN apt-get update && apt-get install -y \
    libboost-all-dev \
    libeigen3-dev \
    libarmadillo-dev \
    libdlib-dev \
    libmlpack-dev \
    && rm -rf /var/lib/apt/lists/*

# 5. OPENCV - FIXED CUDNN PATHS
WORKDIR /tmp
RUN apt-get update && apt-get install -y libcudnn9-dev-cuda-12 && \
    git clone --depth 1 https://github.com/opencv/opencv.git && \
    git clone --depth 1 https://github.com/opencv/opencv_contrib.git && \
    cd opencv && mkdir build && cd build && \
    cmake -D CMAKE_BUILD_TYPE=RELEASE \
          -D CMAKE_INSTALL_PREFIX=/usr/local \
          -D OPENCV_EXTRA_MODULES_PATH=/tmp/opencv_contrib/modules \
          -D WITH_CUDA=ON \
          -D WITH_CUDNN=ON \
          -D OPENCV_DNN_CUDA=ON \
          -D CUDA_ARCH_BIN=8.6 \
          -D WITH_EIGEN=ON \
          -D WITH_V4L=ON \
          -D BUILD_opencv_python3=ON \
          -D WITH_NVCUVID=OFF \
          -D WITH_NVCUVENC=OFF \
          -D BUILD_TESTS=OFF \
          -D BUILD_PERF_TESTS=OFF \
          -D BUILD_EXAMPLES=OFF \
          .. && \
    make -j1 && make install && \
    cd / && rm -rf /tmp/opencv*

# 6. SHARK
RUN git clone --recursive https://github.com/Shark-ML/Shark.git /tmp/Shark && \
    cd /tmp/Shark && \
    mkdir build && cd build && \
    cmake -D BUILD_EXAMPLES=OFF \
          -D BUILD_TESTING=OFF \
          -D ENABLE_HDF5=ON \
          .. && \
    make -j4 && \
    make install && \
    ldconfig && \
    rm -rf /tmp/Shark

# 7. PYTORCH
RUN pip3 install --no-cache-dir --break-system-packages \
    torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124

# 8. USER
ARG USERNAME=keqingli1129
ARG USER_ID=1000
ARG GROUP_ID=1000

RUN groupadd -g ${GROUP_ID} ${USERNAME} && \
    useradd -m -u ${USER_ID} -g ${USERNAME} -s /bin/bash ${USERNAME} && \
    usermod -aG sudo ${USERNAME} && \
    echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

RUN echo "source /opt/ros/jazzy/setup.bash" >> /home/${USERNAME}/.bashrc

USER ${USERNAME}
WORKDIR /workspace
CMD ["/bin/bash"]




