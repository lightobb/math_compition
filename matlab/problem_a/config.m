% config.m - 烟幕干扰弹投放策略问题常量定义 (脚本)
% CUMCM-2025 Problem A

%% 物理常量
g = 9.8;                % 重力加速度 (m/s^2)

%% 导弹参数
v_missile = 300;        % 导弹飞行速度 (m/s)
missile_init = [         % 导弹初始位置 (x, y, z)
    20000,     0, 2000;  % M1
    19000,   600, 2100;  % M2
    18000,  -600, 1900   % M3
];

%% 无人机参数
v_uav_min = 70;         % 无人机最小速度 (m/s)
v_uav_max = 140;        % 无人机最大速度 (m/s)
uav_init = [             % 无人机初始位置 (x, y, z)
    17800,     0, 1800;  % FY1
    12000,  1400, 1400;  % FY2
     6000, -3000,  700;  % FY3
    11000,  2000, 1800;  % FY4
    13000, -2000, 1300   % FY5
];

%% 目标参数
false_target = [0, 0, 0];           % 假目标位置
real_target_base = [0, 200, 0];     % 真实目标底面中心
real_target_radius = 7;              % 真实目标半径 (m)
real_target_height = 10;             % 真实目标高度 (m)
real_target_center = [0, 200, 5];   % 真实目标中心 (简化点)

%% 烟幕弹参数
cloud_radius = 10;      % 烟幕有效半径 (m)
cloud_lifetime = 20;    % 烟幕有效持续时间 (s)
cloud_sink_speed = 3;   % 烟幕沉降速度 (m/s)
bomb_interval_min = 1;  % 炸弹最小投放间隔 (s)

%% 时间参数
dt = 0.001;             % 数值计算时间步长 (s)
T_buffer = 5;           % 额外缓冲时间 (s)
