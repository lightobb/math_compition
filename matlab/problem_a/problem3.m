%% Problem 3 - FY1三弹干扰M1
% 输出 result1.xlsx (按模板格式)
clear; close all; config;

fprintf('========== Problem 3: FY1三弹干扰M1 ==========\n\n');

uav_id = 1; missile_id = 1;
T_calc = norm(missile_init(1,:))/v_missile + T_buffer;
dt_coarse = 0.01;  % 优化阶段粗步长

%% 多起点优化
lb = [0, v_uav_min, 0,0.5, 1,0.5, 2,0.5];
ub = [2*pi, v_uav_max, 50,15, 50,15, 50,15];

starts = [
    pi, 120, 0.5,4.0, 6.0,4.0, 11.5,4.0;
    pi, 120, 0.5,3.6, 6.0,3.6, 11.5,3.6;
    pi, 130, 0.5,4.0, 6.0,4.0, 11.5,4.0;
    pi, 110, 0.5,4.0, 6.0,4.0, 11.5,4.0;
    pi, 120, 1.0,3.5, 6.5,3.5, 12.0,3.5;
    ];

best_x = []; best_f = inf;  % fmincon 最小化, best_f 存最小的 fval

% 有限差分步长需要足够大才能在粗步长下检测到梯度
fd_step = [1e-3, 1e-1, 1e-3, 1e-3, 1e-3, 1e-3, 1e-3, 1e-3];
opts = optimoptions('fmincon','Algorithm','sqp','Display','iter',...
    'MaxIterations',300,'MaxFunctionEvaluations',2000,...
    'StepTolerance',1e-6,'OptimalityTolerance',1e-6,...
    'FiniteDifferenceStepSize',fd_step);

% 用匿名函数捕获 dt_coarse, 返回 -T (最大化遮蔽时长)
obj_fun = @(x) obj_p3_opt(x, dt_coarse);

for i = 1:size(starts,1)
    fprintf('  起点 %d/%d ...\n', i, size(starts,1));
    try
        [x_opt, fval] = fmincon(obj_fun, starts(i,:), [],[],[],[],lb,ub,@nlc_p3,opts);
        if fval < best_f
            best_f = fval;
            best_x = x_opt;
        end
        fprintf('  起点 %d 完成, T=%.4f\n', i, -fval);
    catch ME
        fprintf('  起点 %d 出错: %s\n', i, ME.message);
    end
end

%% 用精步长重新计算最终结果
fprintf('\n--- 用精步长验证最优解 ---\n');
theta_opt = best_x(1); v_opt = best_x(2);

uav_data = [rad2deg(theta_opt), v_opt];
bomb_data = zeros(3, 9);
all_cloud = [];

for j = 1:3
    td = best_x(2+2*j-1); tf = best_x(2+2*j);
    [det_pos, det_time] = bomb_detonation(uav_id, theta_opt, v_opt, td, tf);
    drop_pos = uav_position(uav_id, td, theta_opt, v_opt);
    T_single = compute_shielding_los(missile_id, [det_pos, det_time], T_calc);
    bomb_data(j,:) = [1, j, drop_pos, det_pos, T_single];
    fprintf('\n炸弹%d (FY010%d): 投放(%.1f,%.1f,%.1f) 引爆(%.1f,%.1f,%.1f) T=%.4fs\n',...
        j, j, drop_pos, det_pos, T_single);
    all_cloud = [all_cloud; det_pos, det_time];
end

[total_time, intervals] = compute_shielding_los(1, all_cloud, T_calc);
fprintf('\n总遮蔽时长: %.6f s\n', total_time);
if ~isempty(intervals)
    for i = 1:size(intervals,1)
        fprintf('  区间 %d: [%.4f, %.4f] s\n', i, intervals(i,1), intervals(i,2));
    end
end

best_T = total_time;

%% 写入 result1.xlsx
write_result_xlsx('result1.xlsx', 3, uav_data, bomb_data);
fprintf('\n========== Problem 3 完成 ==========\n');
save('problem3_result.mat', 'best_x', 'best_T', 'uav_data', 'bomb_data');

%% ===== 局部函数 =====
function neg_T = obj_p3_opt(x, dt_c)
    all_cloud = [];
    for j = 1:3
        td = x(2+2*j-1); tf = x(2+2*j);
        if tf > 0 && td >= 0
            [det_pos, det_time] = bomb_detonation(1, x(1), x(2), td, tf);
            all_cloud = [all_cloud; det_pos, det_time];
        end
    end
    neg_T = -compute_shielding_los(1, all_cloud, 72, dt_c);
end

function [c,ceq] = nlc_p3(x)
    c = [1-(x(5)-x(3)); 1-(x(7)-x(5))];
    ceq = [];
end
