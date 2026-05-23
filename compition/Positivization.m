function X_pos = Positivization(X, cols)
% POSITIVIZATION 极小值指标正向化 (min → max)
%   X_pos = Positivization(X, cols)
%   输入:
%     X    - 原始数据矩阵 (m × n), m个评价对象, n个指标
%     cols - 需正向化的列索引向量 (1 × k)
%            这些列将被视为极小值指标, 转换为极大值指标
%   输出:
%     X_pos - 正向化后的矩阵 (m × n), 其他列保持不变
%
%   转换公式: x' = max(x) - x

X_pos = X;

for j = cols(:)'
    xj = X(:, j);
    X_pos(:, j) = max(xj) - xj;
end
end
