# 大作业

#### 软件架构
软件架构说明：
本项目基本结构直接沿用DecEco Studio初始化鸿蒙APP的文件结构，其中`entry`为软件入口代码，也是前端代码所在处，`entry/src/main/cangjie`为本次大作业所写的前端UI、服务代码；`job_backend`为后端代码所在处，其中`job_backend/src/main.cj`为后端主体代码。

#### 使用说明

运行该软件前，本地需要安装并配置好仓颉语言相关环境。
先启动后端：在`job_backend`目录下运行`cjpm run`，本地会自动编译运行后端服务，终端显示`Backend is running at http://127.0.0.1:8080`即说明运行成功；
再运行前端：在DevEco Studio中打开此项目，待DevEco Studio配置好后，运行华为虚拟机，然后运行该软件，虚拟机中会自动打开该软件；
然后注册登录。