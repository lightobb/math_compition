%% Problem 5 - 五无人机多弹协同干扰三导弹
% FY1-FY5 各投放最多3枚烟幕弹, 干扰 M1, M2, M3
% 输出 result3.xlsx (按模板格式)
clear; close all; config;

fprintf('========== Problem 5: 五无人机协同干扰三导弹 ==========\n\n');

T_calc = 80;
dt_coarse = 0.01;

%% 分配: FY1→M1, FY2→M2, FY3→M3, FY4→M1, FY5→M3
assignments = [1, 2, 3, 1, 3];
n_b = 3;

all_bomb_data = [];
all_uav_data = zeros(5, 2);

%% 启发式目标点: 飞向导弹弹道与真实目标之间的区域
% M1: y≈0, LOS→T y∈[0,200], 拦截区y≈100
% M2: y≈600→0, LOS→T y∈[200,600], 拦截区y≈400
% M3: y≈-600→0, LOS→T y∈[-600,200], 拦截区y≈-200
intercept_pts = [
    0, 100;    % M1 拦截参考点
    3000, 400;  % M2 拦截参考点
    4000, -200; % M3 拦截参考点
    0, 100;    % M1 (FY4)
    4000, -200; % M3 (FY5)
];

for uid = 1:5
    mid = assignments(uid);
    uav_pos = uav_init(uid, :);
    ref_pt = intercept_pts(uid, :);
    dir_ref = atan2(ref_pt(2) - uav_pos(2), ref_pt(1) - uav_pos(1));

    fprintf('  搜索 FY%02d → M%d (ref_dir=%.1f°) ...\n', uid, mid, rad2deg(dir_ref));

    best_T = 0; best_params = [];

    % 扩大搜索: 方向±60°, 速度80~140, 多种投放方案
    theta_list = dir_ref + linspace(-1.0, 1.0, 15);
    v_list = [80, 100, 120, 140];

    for ti = 1:length(theta_list)
        th = theta_list(ti);
        for vi = 1:length(v_list)
            v = v_list(vi);

            % 计算到参考点的飞行时间
            dist_to_ref = norm(ref_pt - uav_pos(1:2));
            t_ref = dist_to_ref / v / 2;  % 飞一半距离时投放

            % 5组投放方案: 围绕t_ref分布
            for si = 1:8
                td1 = max(0.1, t_ref * (0.3 + 0.1*si));
                tf_base = min(15, max(0.5, dist_to_ref/v * 0.05));

                for tf_mult = [0.8, 1.0, 1.2]
                    x = [th, v, ...
                         td1,          tf_base*tf_mult, ...
                         td1+1.5,      tf_base*tf_mult*0.9, ...
                         td1+3.0,      tf_base*tf_mult*0.8];

                    % 边界检查
                    if any(x(3:2:end) < 0) || any(x(3:2:end) > 50), continue; end
                    if any(x(4:2:end) < 0.1) || any(x(4:2:end) > 15), continue; end
                    if (x(5)-x(3) < 1) || (x(7)-x(5) < 1), continue; end

                    T = obj_uav_eval(x, uid, mid, 3, dt_coarse);

                    if T > best_T
                        best_T = T;
                        best_params = x;
                    end
                end
            end
        end
    end

    if isempty(best_params)
        best_params = [dir_ref, 100, 1, 3.5, 5, 3.5, 9, 3.5];
    end

    th_opt = best_params(1); v_opt = best_params(2);
    all_uav_data(uid,:) = [rad2deg(th_opt), v_opt];

    fprintf('  FY%02d (→M%d): dir=%.1f° v=%.0f T_coarse=%.4f\n', uid, mid, rad2deg(th_opt), v_opt, best_T);

    for b = 1:n_b
        td = best_params(2+2*b-1); tf = best_params(2+2*b);
        [det_pos, det_time] = bomb_detonation(uid, th_opt, v_opt, td, tf);
        drop_pos = uav_position(uid, td, th_opt, v_opt);
        T_b = compute_shielding_los(mid, [det_pos, det_time], T_calc);
        fprintf('    弹%d: 投放(%.0f,%.0f,%.0f) 引爆(%.0f,%.0f,%.0f) det_t=%.2f T=%.4fs\n',...
            b, drop_pos, det_pos, det_time, T_b);
        % 存储: [uid, bomb_idx, drop_x,y,z, det_x,y,z, T_b, det_time, mid]
        all_bomb_data = [all_bomb_data; uid, b, drop_pos, det_pos, T_b, det_time, mid];
    end
end

%% 综合评估: 用存储的det_time精确计算
fprintf('\n--- 综合评估 (精步长, 精确det_time) ---\n');
total_all = 0;

for mid = 1:3
    clouds_full = [];
    for r = 1:size(all_bomb_data,1)
        det_p = all_bomb_data(r,6:8);
        det_t = all_bomb_data(r,10);  % 直接使用存储的det_time
        clouds_full = [clouds_full; det_p, det_t];
    end

    T_m = compute_shielding_los(mid, clouds_full, T_calc);
    fprintf('M%d: %.6f s\n', mid, T_m);
    total_all = total_all + T_m;
end
fprintf('总遮蔽时长合计: %.6f s\n', total_all);

%% 写入 result3.xlsx
% 调整格式: 去掉det_time列
bomb_data_out = all_bomb_data(:,[1:9,11]);
write_result_xlsx('result3.xlsx', 5, all_uav_data, bomb_data_out);
fprintf('\n========== Problem 5 完成 ==========\n');
save('problem5_result.mat', 'all_uav_data', 'all_bomb_data', 'total_all');

%% 局部函数
function T = obj_uav_eval(x, uav_id, missile_id, n_bombs, dt_c)
    all_cloud = [];
    for b = 1:n_bombs
        td = x(2+2*b-1); tf = x(2+2*b);
        if tf > 0 && td >= 0
            [det_pos, det_time] = bomb_detonation(uav_id, x(1), x(2), td, tf);
            all_cloud = [all_cloud; det_pos, det_time];
        end
    end
    T = compute_shielding_los(missile_id, all_cloud, 80, dt_c);
end
