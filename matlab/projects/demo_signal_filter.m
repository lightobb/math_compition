% 信号滤波演示：生成含噪信号 → 设计低通滤波器 → 滤波并绘图

% 参数
fs = 1000;              % 采样频率 1000 Hz
t = 0:1/fs:1;           % 时间向量 1 秒
f_signal = 50;          % 有用信号频率 50 Hz
f_noise = 300;          % 高频噪声 300 Hz

% 生成信号
clean = sin(2 * pi * f_signal * t);
noise = 0.5 * sin(2 * pi * f_noise * t);
noisy = clean + noise;

% 设计巴特沃斯低通滤波器（截止频率 100 Hz，4 阶）
fc = 100;
[b, a] = butter(4, fc / (fs / 2), 'low');

% 滤波
filtered = filtfilt(b, a, noisy);

% 绘图
figure('Position', [200, 200, 800, 600]);

subplot(3, 1, 1);
plot(t, noisy);
title('含噪信号 (50 Hz + 300 Hz 噪声)');
xlabel('时间 (s)'); ylabel('幅值');
grid on;

subplot(3, 1, 2);
plot(t, filtered);
title('低通滤波后 (截止频率 100 Hz)');
xlabel('时间 (s)'); ylabel('幅值');
grid on;

subplot(3, 1, 3);
plot(t, clean, 'b-', 'LineWidth', 1.5); hold on;
plot(t, filtered, 'r--', 'LineWidth', 1.5);
title('原始信号 vs 滤波后信号');
xlabel('时间 (s)'); ylabel('幅值');
legend('原始', '滤波后');
grid on;

% 输出对比指标
mse = mean((clean - filtered).^2);
fprintf('均方误差 (MSE): %.6f\n', mse);
fprintf('信噪比改善: 完成\n');
