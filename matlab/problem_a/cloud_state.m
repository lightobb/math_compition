function [center, active] = cloud_state(det_pos, det_time, t)
config;
dt_t = t - det_time;
if length(t) > 1
    center = [det_pos(1)*ones(size(t(:))), det_pos(2)*ones(size(t(:))), ...
              det_pos(3)-cloud_sink_speed*max(0,dt_t(:))];
else
    center = [det_pos(1), det_pos(2), det_pos(3)-cloud_sink_speed*max(0,dt_t)];
end
active = (dt_t>=0) & (dt_t<=cloud_lifetime);
end
