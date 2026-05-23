function [total_time, intervals] = compute_shielding_cloud(missile_id, cloud_params, T_end, dt_override)
	config;
	if nargin >= 4 && ~isempty(dt_override)
		dt = dt_override;
	end

	if isempty(cloud_params), total_time = 0; intervals = []; return; end

	t_vec = (0:dt:T_end)';
	n_steps = length(t_vec);

	M_all = missile_position(missile_id, t_vec);

	shielded = false(n_steps, 1);

	for k = 1:size(cloud_params, 1)
		det_pos = cloud_params(k, 1:3);
		det_time = cloud_params(k, 4);
		[C_all, act_all] = cloud_state(det_pos, det_time, t_vec);
		if ~any(act_all), continue; end

		dist = sqrt(sum((M_all - C_all).^2, 2));
		this_shielded = act_all & (dist <= cloud_radius);
		shielded(this_shielded) = true;
	end

	d_changes = diff([false; shielded; false]);
	start_idx = find(d_changes == 1);
	end_idx = find(d_changes == -1) - 1;
	intervals = [t_vec(start_idx), t_vec(end_idx)];
	total_time = sum(t_vec(end_idx) - t_vec(start_idx));
end
