%% Problem 1 - 直接计算
% FY1 以 120 m/s 飞向假目标, 1.5s后投弹, 3.6s后引爆
% 计算对 M1 的有效遮蔽时长

clear; close all;
config;

fprintf('========== Problem 1 ==========\n\n');

%% 参数设定
uav_id = 1;         % FY1
missile_id = 1;     % M1
v = 120;            % 飞行速度 120 m/s

% 飞向假目标 (0,0): 从 (17800, 0) 指向 (0, 0)
% 方向角: 指向 -x 方向, 即 pi
theta = pi;

t_drop = 1.5;       % 投放时刻
t_fuse = 3.6;       % 引信时间

%% 计算炸弹引爆参数
[det_pos, det_time] = bomb_detonation(uav_id, theta, v, t_drop, t_fuse);

fprintf('投放点: (%.2f, %.2f, %.2f)\n', uav_position(uav_id, t_drop, theta, v));
fprintf('引爆点: (%.2f, %.2f, %.2f)\n', det_pos);
fprintf('引爆时刻: %.4f s\n', det_time);

%% 计算导弹到达假目标的时间
M_init = missile_init(missile_id, :);
T_missile = norm(M_init) / v_missile;
T_end = T_missile + T_buffer;
fprintf('导弹到达假目标时间: %.4f s\n', T_missile);

%% 模型1: 视线遮蔽模型
fprintf('\n--- 视线遮蔽模型 ---\n');
cloud_params = [det_pos, det_time];
[total_los, intervals_los] = compute_shielding_los(missile_id, cloud_params, T_end);
fprintf('有效遮蔽总时长: %.6f s\n', total_los);
if ~isempty(intervals_los)
    for i = 1:size(intervals_los, 1)
        fprintf('  遮蔽区间 %d: [%.4f, %.4f] (持续 %.6f s)\n', ...
            i, intervals_los(i,1), intervals_los(i,2), intervals_los(i,2)-intervals_los(i,1));
    end
end

%% 模型2: 导弹入云模型
fprintf('\n--- 导弹入云模型 ---\n');
[total_cloud, intervals_cloud] = compute_shielding_cloud(missile_id, cloud_params, T_end);
fprintf('有效遮蔽总时长: %.6f s\n', total_cloud);
if ~isempty(intervals_cloud)
    for i = 1:size(intervals_cloud, 1)
        fprintf('  遮蔽区间 %d: [%.4f, %.4f] (持续 %.6f s)\n', ...
            i, intervals_cloud(i,1), intervals_cloud(i,2), intervals_cloud(i,2)-intervals_cloud(i,1));
    end
end

%% 可视化
figure('Position', [100, 100, 1200, 400]);

t_plot = 0:0.01:T_end;

% 导弹轨迹
M_traj = zeros(length(t_plot), 3);
for i = 1:length(t_plot)
    M_traj(i,:) = missile_position(missile_id, t_plot(i));
end

% 子图1: x-y 平面 (俯视图)
subplot(1,3,1);
plot(M_traj(:,1), M_traj(:,2), 'b-', 'LineWidth', 1.5); hold on;
plot(det_pos(1), det_pos(2), 'ro', 'MarkerSize', 10, 'LineWidth', 2);
plot(real_target_center(1), real_target_center(2), 'gs', 'MarkerSize', 10, 'LineWidth', 2);
plot(false_target(1), false_target(2), 'kx', 'MarkerSize', 10, 'LineWidth', 2);
xlabel('x (m)'); ylabel('y (m)');
title('俯视图 (x-y平面)');
legend('导弹轨迹', '引爆点', '真实目标', '假目标', 'Location', 'best');
grid on; axis equal;

% 子图2: x-z 平面
subplot(1,3,2);
plot(M_traj(:,1), M_traj(:,3), 'b-', 'LineWidth', 1.5); hold on;
plot(det_pos(1), det_pos(3), 'ro', 'MarkerSize', 10, 'LineWidth', 2);
plot(real_target_center(1), real_target_center(3), 'gs', 'MarkerSize', 10, 'LineWidth', 2);
xlabel('x (m)'); ylabel('z (m)');
title('侧视图 (x-z平面)');
legend('导弹轨迹', '引爆点', '真实目标', 'Location', 'best');
grid on;

% 子图3: 距离-时间曲线
subplot(1,3,3);
dist_to_target = sqrt(sum((M_traj - real_target_center).^2, 2));
plot(t_plot, dist_to_target, 'b-', 'LineWidth', 1.5);
xlabel('时间 (s)'); ylabel('导弹到真实目标距离 (m)');
title('导弹到真实目标距离');
grid on;

sgtitle('Problem 1: FY1单弹干扰M1');

fprintf('\n========== Problem 1 完成 ==========\n');
