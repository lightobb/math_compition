function pos = missile_position(missile_id, t)
config;
if missile_id < 1 || missile_id > 3, error('导弹编号必须为 1, 2 或 3'); end
xi = missile_init(missile_id, :);
di = norm(xi);
dir = -xi / di;
v = v_missile * dir;
if length(t) > 1
    pos = [xi(1)+v(1)*t(:), xi(2)+v(2)*t(:), xi(3)+v(3)*t(:)];
else
    pos = xi + v * t;
end
end
