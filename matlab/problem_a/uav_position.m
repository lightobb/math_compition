function pos = uav_position(uav_id, t, theta, v)
config;
x0 = uav_init(uav_id, :);
pos = [x0(1)+v*cos(theta)*t, x0(2)+v*sin(theta)*t, x0(3)];
end
