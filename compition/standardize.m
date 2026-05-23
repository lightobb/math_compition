function X_std = standardize(X, dir)
% STANDARDIZE 极差法 (Min-Max) 数据标准化
%   X_std = standardize(X, dir)
%   输入:
%     X   - 原始数据矩阵 (m × n), m个对象, n个指标
%     dir - 指标方向向量 (1 × n), 1=正向, -1=负向
%   输出:
%     X_std - 标准化矩阵 (m × n), 值域 [0, 1]

[m, n] = size(X);
X_std = zeros(m, n);

for j = 1:n
    xj = X(:, j);
    xmin = min(xj);
    xmax = max(xj);
    if xmax - xmin < 1e-12
        X_std(:, j) = 0.5;
    elseif dir(j) == 1
        X_std(:, j) = (xj - xmin) ./ (xmax - xmin);
    else
        X_std(:, j) = (xmax - xj) ./ (xmax - xmin);
    end
end
end
