function x0 = heuristic_init(uav_ids, missile_ids, n_bombs, lb, ub)
config;
x0 = zeros(1, sum(2+2*n_bombs));
idx = 1;
for i = 1:length(uav_ids)
    uid = uav_ids(i);
    uav_pos = uav_init(uid, :);
    best_dist = inf; best_m = 1;
    for m = 1:length(missile_ids)
        mid = missile_ids(m);
        m_pos = missile_init(mid, :);
        d = norm(uav_pos - m_pos);
        if d < best_dist, best_dist = d; best_m = m; end
    end
    m_pos = missile_init(best_m, :);
    T_m = norm(m_pos) / v_missile;
    mid_point = missile_position(best_m, T_m*(0.3+0.1*i));
    dir_vec = mid_point(1:2) - uav_pos(1:2);
    theta0 = atan2(dir_vec(2), dir_vec(1));
    v0 = v_uav_min + (v_uav_max-v_uav_min)*rand();
    x0(idx)=theta0; x0(idx+1)=v0; idx=idx+2;
    for j = 1:n_bombs(i)
        t_to = abs(norm(dir_vec))/max(v0,1)*(0.15+0.15*j);
        x0(idx)=max(lb(idx),min(ub(idx),t_to));
        x0(idx+1)=lb(idx+1)+(ub(idx+1)-lb(idx+1))*(0.3+0.2*j);
        idx=idx+2;
    end
end
end
