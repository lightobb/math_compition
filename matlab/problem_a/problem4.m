%% Problem 4 - 三无人机单弹协同干扰M1
% FY1, FY2, FY3 各投放1枚烟幕弹
% 输出 result2.xlsx (按模板格式)
clear; close all; config;

fprintf('========== Problem 4: 三无人机协同干扰M1 ==========\n\n');

T_calc = norm(missile_init(1,:))/v_missile + T_buffer;
missile_id = 1;
dt_coarse = 0.01;

%% 变量: [th1,v1,td1,tf1, th2,v2,td2,tf2, th3,v3,td3,tf3] (12个)
lb = [0,70,0,0.5, 0,70,0,0.5, 0,70,0,0.5];
ub = [2*pi,140,50,15, 2*pi,140,50,15, 2*pi,140,50,15];

% 启发式起始点: 各无人机飞向M1弹道
% FY1指向目标方向
th1 = pi;
% FY2: 从(12000,1400)指向导弹弹道 (M1从20000,0飞向0,0)
th2 = atan2(-1400, -12000) + pi;  % ≈ 3.257 rad (186.6°)
% FY3: 从(6000,-3000)指向导弹弹道
th3 = atan2(3000, -6000) + pi;   % ≈ 2.678 rad (153.4°)

starts = [
    th1, 120, 1.5, 3.6,  th2, 100, 2.0, 4.0,  th3, 90, 3.0, 4.5;
    th1, 120, 1.0, 4.0,  th2, 100, 2.0, 4.0,  th3, 90, 3.0, 4.5;
    th1, 130, 2.0, 3.5,  th2, 110, 1.5, 3.5,  th3, 100, 2.5, 4.0;
    ];

best_x = []; best_f = inf;
fd_step = [1e-3,1e-1,1e-3,1e-3, 1e-3,1e-1,1e-3,1e-3, 1e-3,1e-1,1e-3,1e-3];
opts = optimoptions('fmincon','Algorithm','sqp','Display','iter',...
    'MaxIterations',400,'MaxFunctionEvaluations',3000,...
    'StepTolerance',1e-6,'OptimalityTolerance',1e-6,...
    'FiniteDifferenceStepSize',fd_step);

obj_fun = @(x) obj_p4_opt(x, dt_coarse);

for i = 1:size(starts,1)
    fprintf('  起点 %d/%d ...\n', i, size(starts,1));
    try
        [x_opt, fval] = fmincon(obj_fun, starts(i,:), [],[],[],[],lb,ub,[],opts);
        if fval < best_f
            best_f = fval;
            best_x = x_opt;
        end
        fprintf('  起点 %d 完成, T=%.4f\n', i, -fval);
    catch ME
        fprintf('  起点 %d 出错: %s\n', i, ME.message);
    end
end

%% 用精步长验证最优解
fprintf('\n--- 用精步长验证最优解 ---\n');

uav_data = zeros(3, 2);
bomb_data = zeros(3, 9);
all_cloud = [];
idx = 1;

for i = 1:3
    th_i = best_x(idx); v_i = best_x(idx+1); idx = idx+2;
    td = best_x(idx); tf = best_x(idx+1); idx = idx+2;

    uav_data(i,:) = [rad2deg(th_i), v_i];

    [det_pos, det_time] = bomb_detonation(i, th_i, v_i, td, tf);
    drop_pos = uav_position(i, td, th_i, v_i);
    T_single = compute_shielding_los(missile_id, [det_pos, det_time], T_calc);
    bomb_data(i,:) = [i, 1, drop_pos, det_pos, T_single];

    fprintf('FY%02d: dir=%.1f° v=%.0f 投放(%.0f,%.0f,%.0f) 引爆(%.0f,%.0f,%.0f) T=%.4fs\n',...
        i, rad2deg(th_i), v_i, drop_pos, det_pos, T_single);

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

%% 写入 result2.xlsx
write_result_xlsx('result2.xlsx', 4, uav_data, bomb_data);
fprintf('\n========== Problem 4 完成 ==========\n');
save('problem4_result.mat', 'best_x', 'best_T', 'uav_data', 'bomb_data');

%% 局部函数
function neg_T = obj_p4_opt(x, dt_c)
    all_cloud = [];
    idx = 1;
    for i = 1:3
        th = x(idx); v = x(idx+1); idx = idx+2;
        td = x(idx); tf = x(idx+1); idx = idx+2;
        if tf > 0 && td >= 0
            [det_pos, det_time] = bomb_detonation(i, th, v, td, tf);
            all_cloud = [all_cloud; det_pos, det_time];
        end
    end
    neg_T = -compute_shielding_los(1, all_cloud, 72, dt_c);
end
