function T_total = objective_shielding(x, uav_ids, missile_ids, n_bombs_per_uav, model)
config;
n_uavs = length(uav_ids);
T_end = 100;
all_cloud_params = [];
idx = 1;
for i = 1:n_uavs
    theta = x(idx); idx = idx + 1;
    v = x(idx); idx = idx + 1;
    for j = 1:n_bombs_per_uav(i)
        t_drop = x(idx); idx = idx + 1;
        t_fuse = x(idx); idx = idx + 1;
        if t_fuse > 0 && t_drop >= 0
            [det_pos, det_time] = bomb_detonation(uav_ids(i), theta, v, t_drop, t_fuse);
            all_cloud_params = [all_cloud_params; det_pos, det_time];
        end
    end
end
T_total = 0;
for m = 1:length(missile_ids)
    mid = missile_ids(m);
    switch lower(model)
        case 'los', T_total = T_total + compute_shielding_los(mid, all_cloud_params, T_end);
        case 'cloud', T_total = T_total + compute_shielding_cloud(mid, all_cloud_params, T_end);
    end
end
end
