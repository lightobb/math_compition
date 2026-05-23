%% 拥堵敏感度计算
% 公式: 拥堵敏感度 = 0.5 * Z_游览耗时 + 0.5 * Z_通勤距离
clear; close all;

% 读取数据
raw = readcell('date.xlsx', 'Sheet', '拥堵敏感度');
names   = raw(2:end, 1);                    % 景点名
time    = cell2mat(raw(2:end, 2));          % 游览耗时
dist    = cell2mat(raw(2:end, 3));          % 通勤距离
like    = cell2mat(raw(2:end, 5));          % 喜好度

fprintf('========== 拥堵敏感度计算 ==========\n\n');

% 标准化 (均为正向指标, 调用 standardize.m)
X = [time, dist];
X_std = standardize(X, [1, 1]);
Z_time = X_std(:, 1);
Z_dist = X_std(:, 2);

% 拥堵敏感度 = 0.5 * 游览耗时 + 0.5 * 通勤距离
CS = 0.5 * Z_time + 0.5 * Z_dist;

% 打印结果
fprintf('景点         游览耗时  Z_time   通勤距离  Z_dist   拥堵敏感度\n');
fprintf('----------------------------------------------------------\n');
for i = 1:length(names)
    fprintf('%-12s %7.2f  %7.4f  %7.2f  %7.4f  %10.4f\n', ...
        string(names{i}), time(i), Z_time(i), dist(i), Z_dist(i), CS(i));
end

fprintf('\n=== 拥堵敏感度排名 (高->低) ===\n');
[~, ord] = sort(CS, 'descend');
for k = 1:length(ord)
    fprintf('  %2d. %s: %.4f\n', k, string(names{ord(k)}), CS(ord(k)));
end

% 写回 Excel
out = cell(length(names)+1, 5);
out(1,:) = {'景点', '游览耗时', '通勤距离', '拥堵敏感度', '喜好度'};
for i = 1:length(names)
    out{i+1, 1} = names{i};
    out{i+1, 2} = time(i);
    out{i+1, 3} = dist(i);
    out{i+1, 4} = round(CS(i), 4);
    out{i+1, 5} = like(i);
end
writecell(out, 'date_output.xlsx', 'Sheet', '拥堵敏感度');
fprintf('\n结果已保存: date_output.xlsx\n');
