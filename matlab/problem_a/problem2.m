%% Problem 2 - 单无人机单弹优化
% FY1 投放1枚烟幕弹干扰 M1, 最大化遮蔽时长
% 使用多起点fmincon局部优化

clear; close all;
config;

fprintf('========== Problem 2: FY1单弹干扰M1 优化 ==========\n\n');

uav_id = 1; missile_id = 1; model = 'los';

M_init = missile_init(1, :);
T_end_calc = norm(M_init) / v_missile + T_buffer;
fprintf('仿真时长: %.1f s\n', T_end_calc);

%% 目标函数
obj_fun = @(x) -compute_shielding_single(x, uav_id, missile_id, T_end_calc);

%% 变量: [theta, v, t_drop, t_fuse]
lb = [0, v_uav_min, 0, 0.5];
ub = [2*pi, v_uav_max, 50, 15];

%% 多个起始点 (包括Problem1的已知解及其变体)
start_points = [
    pi,          120, 1.5,  3.6;   % Problem 1 参数
    pi,          120, 0.5,  3.6;   % 更早投放
    pi,          120, 2.5,  3.6;   % 更晚投放
    pi,          120, 1.5,  2.0;   % 更短引信
    pi,          120, 1.5,  5.0;   % 更长引信
    pi,          100, 1.5,  3.6;   % 更慢
    pi,          140, 1.5,  3.6;   % 更快
    pi-0.1,      120, 1.5,  3.6;   % 略偏
    pi+0.1,      120, 1.5,  3.6;   % 略偏
    0,           120, 1.5,  3.6;   % 反方向
    pi/2,        120, 1.5,  3.6;   % 垂直
    3*pi/2,      120, 1.5,  3.6;   % 垂直
    ];
n_starts = size(start_points, 1) + 10;  % 额外10个随机起点

fprintf('运行 %d 个起点的局部优化...\n', n_starts);

options = optimoptions('fmincon', 'Algorithm', 'sqp', 'Display', 'off', ...
    'MaxIterations', 500, 'MaxFunctionEvaluations', 3000, ...
    'OptimalityTolerance', 1e-8, 'StepTolerance', 1e-8);

best_x = []; best_fval = inf;
rng(42);

for i = 1:n_starts
    if i <= size(start_points, 1)
        x0 = start_points(i, :);
    else
        x0 = lb + (ub - lb) .* rand(1, 4);
    end

    try
        [x_opt, fval] = fmincon(obj_fun, x0, [], [], [], [], lb, ub, [], options);
        if fval < best_fval
            best_fval = fval;
            best_x = x_opt;
        end
    catch
    end
end

%% 输出结果
fprintf('\n========== 优化结果 ==========\n');
fprintf('最优遮蔽时长: %.6f s\n', -best_fval);

theta_opt = best_x(1); v_opt = best_x(2);
t_drop_opt = best_x(3); t_fuse_opt = best_x(4);

fprintf('飞行方向 θ = %.4f rad (%.2f°)\n', theta_opt, rad2deg(theta_opt));
fprintf('飞行速度 v = %.2f m/s\n', v_opt);
fprintf('投放时刻 t_drop = %.4f s\n', t_drop_opt);
fprintf('引信时间 t_fuse = %.4f s\n', t_fuse_opt);

[det_pos, det_time] = bomb_detonation(uav_id, theta_opt, v_opt, t_drop_opt, t_fuse_opt);
fprintf('引爆点: (%.2f, %.2f, %.2f)\n', det_pos);
fprintf('引爆时刻: %.4f s\n', det_time);

cloud_params = [det_pos, det_time];
[total_time, intervals] = compute_shielding_los(missile_id, cloud_params, T_end_calc);
fprintf('\n总遮蔽时长: %.6f s\n', total_time);
if ~isempty(intervals)
    for i = 1:size(intervals, 1)
        fprintf('  区间 %d: [%.4f, %.4f] s\n', i, intervals(i,1), intervals(i,2));
    end
end

%% 与Problem1结果比较
fprintf('\n--- 与Problem1比较 ---\n');
[det_p1, det_t_p1] = bomb_detonation(1, pi, 120, 1.5, 3.6);
T_p1 = compute_shielding_los(1, [det_p1, det_t_p1], T_end_calc);
fprintf('Problem1 遮蔽时长: %.6f s\n', T_p1);
fprintf('提升: %.2f%%\n', (total_time/T_p1 - 1)*100);

%% 可视化
figure('Position', [100, 100, 1400, 450]);
t_plot = linspace(0, T_end_calc, 2000);
M_traj = zeros(length(t_plot), 3);
for i = 1:length(t_plot)
    M_traj(i,:) = missile_position(missile_id, t_plot(i));
end

subplot(1,3,1);
plot(M_traj(:,1), M_traj(:,2), 'b-', 'LineWidth', 1.5); hold on;
plot(det_pos(1), det_pos(2), 'ro', 'MarkerSize', 12, 'LineWidth', 2);
plot(det_p1(1), det_p1(2), 'md', 'MarkerSize', 10, 'LineWidth', 1.5);
plot(real_target_center(1), real_target_center(2), 'gs', 'MarkerSize', 12, 'LineWidth', 2);
xlabel('x (m)'); ylabel('y (m)'); title('俯视图');
legend('导弹', '最优引爆点', 'P1引爆点', '真实目标', 'Location', 'best');
grid on; axis equal;

subplot(1,3,2);
plot(M_traj(:,1), M_traj(:,3), 'b-', 'LineWidth', 1.5); hold on;
plot(det_pos(1), det_pos(3), 'ro', 'MarkerSize', 12, 'LineWidth', 2);
plot(det_p1(1), det_p1(3), 'md', 'MarkerSize', 10, 'LineWidth', 1.5);
plot(real_target_center(1), real_target_center(3), 'gs', 'MarkerSize', 12, 'LineWidth', 2);
xlabel('x (m)'); ylabel('z (m)'); title('侧视图 (x-z)');
legend('导弹', '最优引爆点', 'P1引爆点', '真实目标', 'Location', 'best'); grid on;

subplot(1,3,3);
dist_opt = zeros(length(t_plot), 1);
dist_p1 = zeros(length(t_plot), 1);
for i = 1:length(t_plot)
    M = missile_position(missile_id, t_plot(i));

    [C_opt, act_opt] = cloud_state(det_pos, det_time, t_plot(i));
    if act_opt
        ld = real_target_center - M; ll = norm(ld);
        CM = C_opt - M;
        d = norm(cross(CM, ld)) / ll;
        s = dot(CM, ld) / (ll^2);
        dist_opt(i) = (s>=0 && s<=1) * d + (s<0 || s>1) * 1e6;
    else
        dist_opt(i) = 1e6;
    end

    [C_p1, act_p1] = cloud_state(det_p1, det_t_p1, t_plot(i));
    if act_p1
        ld = real_target_center - M; ll = norm(ld);
        CM = C_p1 - M;
        d = norm(cross(CM, ld)) / ll;
        s = dot(CM, ld) / (ll^2);
        dist_p1(i) = (s>=0 && s<=1) * d + (s<0 || s>1) * 1e6;
    else
        dist_p1(i) = 1e6;
    end
end
semilogy(t_plot, dist_opt, 'b-', 'LineWidth', 1.5, 'DisplayName', '最优'); hold on;
semilogy(t_plot, dist_p1, 'm--', 'LineWidth', 1, 'DisplayName', 'P1');
yline(cloud_radius, 'r--', 'LineWidth', 1.5);
xlabel('时间 (s)'); ylabel('云到视线距离 (m)'); title('遮蔽效果对比');
legend('Location', 'best'); grid on; ylim([1, 1e6]);

sgtitle('Problem 2: FY1单弹最优策略 vs Problem 1');

fprintf('\n========== Problem 2 完成 ==========\n');
save('problem2_result.mat', 'best_x', 'best_fval', 'det_pos', 'det_time', ...
    'theta_opt', 'v_opt', 't_drop_opt', 't_fuse_opt', 'total_time');

function T = compute_shielding_single(x, uav_id, missile_id, T_end)
    [det_pos, det_time] = bomb_detonation(uav_id, x(1), x(2), x(3), x(4));
    T = compute_shielding_los(missile_id, [det_pos, det_time], T_end);
end
