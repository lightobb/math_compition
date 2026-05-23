function [c, ceq] = constraints_shielding(x, uav_ids, n_bombs_per_uav)
% constraints_shielding - 非线性约束
%   约束: 同一无人机的炸弹投放间隔 ≥ 1s
%   c: 不等式约束 c(x) ≤ 0
%   ceq: 等式约束 ceq(x) = 0

n_uavs = length(uav_ids);
c = [];
idx = 1;

for i = 1:n_uavs
    idx = idx + 2;  % 跳过 theta, v

    t_drops = zeros(n_bombs_per_uav(i), 1);
    for j = 1:n_bombs_per_uav(i)
        t_drops(j) = x(idx);
        idx = idx + 2;  % 跳过 t_drop, t_fuse
    end

    % 投放间隔约束: t_drop_{j} - t_drop_{j-1} ≥ 1
    % 即: 1 - (t_drop_j - t_drop_{j-1}) ≤ 0
    for j = 2:length(t_drops)
        c = [c; 1 - (t_drops(j) - t_drops(j-1))];
    end
end

ceq = [];
end
