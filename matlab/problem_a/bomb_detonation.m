function [det_pos, det_time] = bomb_detonation(uav_id, theta, v, t_drop, t_fuse)
config;
drop_pos = uav_position(uav_id, t_drop, theta, v);
det_time = t_drop + t_fuse;
det_pos = zeros(1,3);
det_pos(1) = drop_pos(1) + v*cos(theta)*t_fuse;
det_pos(2) = drop_pos(2) + v*sin(theta)*t_fuse;
det_pos(3) = drop_pos(3) - 0.5*g*t_fuse^2;
end
