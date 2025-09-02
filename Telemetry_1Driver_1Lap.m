%% 
% Importing Telemetry Data
filename = 'D:\Telemetry Project\Bahrain_time_series (1).csv';
data = readtable(filename);

% Preprocess Time and Brake Data
rawTimes = string(data.Time);
rawTimes = replace(rawTimes, {'{','}'}, '');
timeParts = extractAfter(rawTimes, "0 days ");
sessionSeconds = seconds(duration(timeParts));
data.BrakePercent = double(strcmpi(data.Brake,'True')) * 100;
if iscell(data.Throttle)
    data.Throttle = str2double(string(data.Throttle));
end

% Filter data for Driver 1 and lap
driverID = 1;
idxDriver = data.DriverNumber == driverID;
uniqueLaps = unique(data.LapNumber(idxDriver));
lapNum = input(['Available laps: ', num2str(uniqueLaps'), '. \nEnter lap: ']);
idxLap = idxDriver & (data.LapNumber == lapNum);
lapIdx = find(idxLap);

% Extract lap data
X  = data.X(lapIdx);
Y  = data.Y(lapIdx);
t  = sessionSeconds(lapIdx);
th = data.Throttle(lapIdx);
sp = data.Speed(lapIdx);
br = data.BrakePercent(lapIdx);
rp = data.RPM(lapIdx);
ge = data.nGear(lapIdx);

% Compute acceleration
sm  = sp * 1000/3600;
acc = [0; diff(sm)./diff(t)];

% Manual sector boundary points
sectorBoundaryPoints = [
   -382, 1222;
     45, 8330;
   7488, 6822;
   2442, 2491;
   2120, 6615;
   2213,  -669;
   6627,   247;
    -54, -3496
];

numSectors = size(sectorBoundaryPoints,1);
sectorTimes = zeros(numSectors,1);

% Find times, fallback to closest if no exact match
for s = 1:numSectors
    idxExact = find(X==sectorBoundaryPoints(s,1) & Y==sectorBoundaryPoints(s,2), 1);
    if ~isempty(idxExact)
        sectorTimes(s) = t(idxExact);
    else
        d = sqrt((X - sectorBoundaryPoints(s,1)).^2 + (Y - sectorBoundaryPoints(s,2)).^2);
        [~, idxClosest] = min(d);
        sectorTimes(s) = t(idxClosest);
        warning('Sector boundary %d not exact; using closest point.', s);
    end
end

% Sort times and reorder points
[sectorTimes, order] = sort(sectorTimes);
sectorBoundaryPoints = sectorBoundaryPoints(order,:);

%% Plot and Animate with Sector Lines
figure('Name',['Lap ',num2str(lapNum),' Driver ',num2str(driverID)],'NumberTitle','off');
tl = tiledlayout(3,4,'TileSpacing','compact','Padding','compact');

% Track animation (3 rows x 2 cols)
nexttile([3 2])
plot(X,Y,'k-','LineWidth',1); hold on; axis equal
ax = gca;                % Get current axes handle
ax.XTickLabel = [];      % Remove x-axis labels
ax.YTickLabel = [];      % Remove y-axis labels
ax.XTick = [];           % Remove tick marks on x-axis
ax.YTick = [];           % Remove tick marks on y-axis
plot(sectorBoundaryPoints(:,1),sectorBoundaryPoints(:,2),'go','MarkerSize', 8,'MarkerFaceColor','g')
hCar = plot(X(1),Y(1),'ro','MarkerFaceColor','r','MarkerSize',12);
title('Car Movement on Track')

drawLines = @() arrayfun(@(x) xline(x,'r-'), sectorTimes);

% Throttle
nexttile(3)
h1 = plot(nan,nan,'b-'); hold on; drawLines();
title('Throttle (%)')
xlim([t(1) t(end)]), ylim([0 100])

% Speed
nexttile(7)
h2 = plot(nan,nan,'b-'); hold on; drawLines();
title('Speed (km/h)')
xlim([t(1) t(end)]), ylim([min(sp) max(sp)])

% Brake
nexttile(11)
h3 = plot(nan,nan,'b-'); hold on; drawLines();
xlabel('Time (s)'), title('Brake (%)')
xlim([t(1) t(end)]), ylim([0 100])

% Acceleration
nexttile(4)
h4 = plot(nan,nan,'b-'); hold on;  drawLines();
title('Acceleration (m/s^2)')
xlim([t(1) t(end)]), ylim([min(acc) max(acc)])

% RPM
nexttile(8)
h5 = plot(nan,nan,'b-'); hold on; drawLines();
title('RPM')
xlim([t(1) t(end)]), ylim([min(rp) max(rp)])

% Gear
nexttile(12)
h6 = plot(nan,nan,'b-'); hold on; drawLines();
xlabel('Time (s)'),title('Gear')
xlim([t(1) t(end)]), ylim([min(ge) max(ge)])

% Animate
for i = 1:length(X)
    set(hCar, 'XData', X(i), 'YData', Y(i));
    set(h1,   'XData', t(1:i), 'YData', th(1:i));
    set(h2,   'XData', t(1:i), 'YData', sp(1:i));
    set(h3,   'XData', t(1:i), 'YData', br(1:i));
    set(h4,   'XData', t(1:i), 'YData', acc(1:i));
    set(h5,   'XData', t(1:i), 'YData', rp(1:i));
    set(h6,   'XData', t(1:i), 'YData', ge(1:i));
    drawnow; pause(0.000001);
end

%% Display KPIs
lapTime     = t(end)-t(1);
maxSpeed    = max(sp);
avgThr      = mean(th);
avgBrk      = mean(br);
avgSpeed    = mean(sp,'omitnan');

fprintf('\nDriver %d Lap %d KPIs:\n',driverID,lapNum);
fprintf('Lap Time      : %.2f s\n',lapTime);
fprintf('Max Speed     : %.2f km/h\n',maxSpeed);
fprintf('Avg Throttle  : %.2f%%\n',avgThr);
fprintf('Avg Brake     : %.2f%%\n',avgBrk);
fprintf('Avg Speed     : %.2f km/h\n',avgSpeed);
