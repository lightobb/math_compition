function write_result_xlsx(filename, problem_id, uav_data, bomb_data)
% write_result_xlsx - 按照模板格式写入xlsx结果文件
% problem_id: 3, 4, 或 5
% uav_data: 无人机参数 (theta_deg, speed)
% bomb_data: 炸弹参数 (uav_idx, bomb_idx, drop_pos, det_pos, duration, [missile_id])

switch problem_id
    case 3  % result1: 1 UAV, 3 bombs, M1
        write_result1(filename, uav_data, bomb_data);
    case 4  % result2: 3 UAVs, 1 bomb each, M1
        write_result2(filename, uav_data, bomb_data);
    case 5  % result3: 5 UAVs, <=3 bombs each, 3 missiles
        write_result3(filename, uav_data, bomb_data);
end
end

function write_result1(filename, uav_data, bomb_data)
    % result1: FY1 + 3 bombs
    % Rows: 1=header, 2-4=bombs, 5=blank, 6=note
    header = {'Movement direction of UAV', 'Movement speed of UAV (m/s)', ...
        'Number of smoke screen interference bomb', ...
        'x coordinate of deployment point of the smoke screen interference bomb (m)', ...
        'y coordinate of deployment point of the smoke screen interference bomb (m)', ...
        'z coordinate of deployment point of the smoke screen interference bomb (m)', ...
        'x coordinate of explosion point of the smoke screen interference bomb (m)', ...
        'y coordinate of explosion point of the smoke screen interference bomb (m)', ...
        'z coordinate of explosion point of the smoke screen interference bomb (m)', ...
        'Duration of effective interference (s)'};

    data = cell(6, 10);
    data(1,:) = header;

    for j = 1:3
        data{1+j, 1} = uav_data(1);      % direction (degrees) - only in row 2
        data{1+j, 2} = uav_data(2);      % speed - only in row 2
        data{1+j, 3} = sprintf('FY010%d', j);  % bomb name
        data{1+j, 4} = bomb_data(j, 3);  % drop x
        data{1+j, 5} = bomb_data(j, 4);  % drop y
        data{1+j, 6} = bomb_data(j, 5);  % drop z
        data{1+j, 7} = bomb_data(j, 6);  % det x
        data{1+j, 8} = bomb_data(j, 7);  % det y
        data{1+j, 9} = bomb_data(j, 8);  % det z
        data{1+j, 10} = bomb_data(j, 9); % duration
    end

    % Row 5: blank (already NaN)
    % Row 6: Note
    data{6, 1} = 'Note: Take the x axis as the positive direction. The counterclockwise direction is positive, with values ranging from 0 to 360 (degree).';

    T = cell2table(data);
    writetable(T, filename, 'WriteVariableNames', false, 'Sheet', 'Sheet1');
    fprintf('结果已写入 %s\n', filename);
end

function write_result2(filename, uav_data, bomb_data)
    % result2: 3 UAVs, 1 bomb each
    header = {'Number of UAV', 'Movement direction of UAV', 'Movement speed of UAV (m/s)', ...
        'x coordinate of deployment point (m)', 'y coordinate of deployment point (m)', ...
        'z coordinate of deployment point (m)', 'x coordinate of explosion point (m)', ...
        'y coordinate of explosion point (m)', 'z coordinate of explosion point (m)', ...
        'Duration of effective interference (s)'};

    data = cell(7, 10);
    data(1,:) = header;

    uav_names = {'FY01', 'FY02', 'FY03'};
    for i = 1:3
        data{1+i, 1} = uav_names{i};
        data{1+i, 2} = uav_data(i, 1);   % direction (deg)
        data{1+i, 3} = uav_data(i, 2);   % speed
        data{1+i, 4} = bomb_data(i, 3);  % drop x
        data{1+i, 5} = bomb_data(i, 4);  % drop y
        data{1+i, 6} = bomb_data(i, 5);  % drop z
        data{1+i, 7} = bomb_data(i, 6);  % det x
        data{1+i, 8} = bomb_data(i, 7);  % det y
        data{1+i, 9} = bomb_data(i, 8);  % det z
        data{1+i, 10} = bomb_data(i, 9); % duration
    end

    % Row 5: blank
    % Row 6: FY10 placeholder (leave blank?)
    data{6, 1} = 'FY10';
    % Row 7: Note
    data{7, 1} = 'Note: Only fill in the number of the selected UAV.';
    data{7, 2} = 'Note: Take the x axis as the positive direction. The counterclockwise direction is positive, with values ranging from 0 to 360 (degree).';

    T = cell2table(data);
    writetable(T, filename, 'WriteVariableNames', false, 'Sheet', 'Sheet1');
    fprintf('结果已写入 %s\n', filename);
end

function write_result3(filename, uav_data, bomb_data)
    % result3: 5 UAVs, <=3 bombs each
    header = {'Number of UAV', 'Movement direction of UAV', 'Movement speed of UAV (m/s)', ...
        'Number of smoke screen interference bomb', ...
        'x coordinate of deployment point (m)', 'y coordinate of deployment point (m)', ...
        'z coordinate of deployment point (m)', 'x coordinate of explosion point (m)', ...
        'y coordinate of explosion point (m)', 'z coordinate of explosion point (m)', ...
        'Duration of effective interference (s)', 'Missile number for interference'};

    % Count total rows: 1 header + sum(bombs) + blanks/notes
    total_bombs = size(bomb_data, 1);
    n_rows = 1 + total_bombs + 3;  % +3 for blank/FY10/note rows
    data = cell(n_rows, 12);
    data(1,:) = header;

    row = 2;
    for i = 1:5
        uav_name = sprintf('FY%02d', i);
        n_bombs_i = sum(bomb_data(:,1) == i);

        for j = 1:n_bombs_i
            bomb_row = find(bomb_data(:,1) == i, j);
            bomb_row = bomb_row(end);

            data{row, 1} = uav_name;
            data{row, 2} = uav_data(i, 1);   % direction (deg)
            data{row, 3} = uav_data(i, 2);   % speed
            data{row, 4} = sprintf('FY%02d%02d', i, j);  % bomb name
            data{row, 5} = bomb_data(bomb_row, 3);  % drop x
            data{row, 6} = bomb_data(bomb_row, 4);  % drop y
            data{row, 7} = bomb_data(bomb_row, 5);  % drop z
            data{row, 8} = bomb_data(bomb_row, 6);  % det x
            data{row, 9} = bomb_data(bomb_row, 7);  % det y
            data{row, 10} = bomb_data(bomb_row, 8); % det z
            data{row, 11} = bomb_data(bomb_row, 9); % duration
            data{row, 12} = bomb_data(bomb_row, 10); % missile id
            row = row + 1;
        end
    end

    % Blank row
    row = row + 1;
    % FY10 placeholder
    data{row, 1} = 'FY10';
    data{row, 4} = 'FY1001';
    row = row + 1;
    data{row, 4} = 'FY1002';
    row = row + 1;
    data{row, 4} = 'FY1003';
    row = row + 1;
    % Note
    data{row, 1} = 'Note: Only fill in the number of the selected UAV.';
    data{row, 2} = 'Note: Take the x axis as the positive direction...';

    T = cell2table(data);
    writetable(T, filename, 'WriteVariableNames', false, 'Sheet', 'Sheet1');
    fprintf('结果已写入 %s\n', filename);
end
