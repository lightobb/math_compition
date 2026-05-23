function [total_time, intervals] = compute_shielding_los(missile_id, cloud_params, T_end, dt_override)
	config;
	if nargin >= 4 && ~isempty(dt_override)
		dt = dt_override;
	end

	if isempty(cloud_params), total_time = 0; intervals = []; return; end

	T = real_target_center;
	t_vec = (0:dt:T_end)';
	n_steps = length(t_vec);

	M_all = missile_position(missile_id, t_vec);
	line_dir = T - M_all;
	line_len_sq = sum(line_dir.^2, 2);
	line_len = sqrt(line_len_sq);
	valid_line = line_len > 1e-6;

	shielded = false(n_steps, 1);

	for k = 1:size(cloud_params, 1)
		det_pos = cloud_params(k, 1:3);
		det_time = cloud_params(k, 4);
		[C_all, act_all] = cloud_state(det_pos, det_time, t_vec);
		if ~any(act_all), continue; end

		CM = C_all - M_all;
		cross_val = cross(CM, line_dir, 2);
		d = sqrt(sum(cross_val.^2, 2)) ./ line_len;
		s = sum(CM .* line_dir, 2) ./ line_len_sq;

		this_shielded = act_all & valid_line & (d <= cloud_radius) & (s >= 0) & (s <= 1);
		shielded(this_shielded) = true;
	end

	d_changes = diff([false; shielded; false]);
	start_idx = find(d_changes == 1);
	end_idx = find(d_changes == -1) - 1;
	intervals = [t_vec(start_idx), t_vec(end_idx)];
	total_time = sum(t_vec(end_idx) - t_vec(start_idx));
end
