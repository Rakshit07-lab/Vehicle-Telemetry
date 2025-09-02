%% Import and Preprocess Telemetry Data
filename = 'D:\Telemetry Project\Bahrain_time_series (1).csv';
data = readtable(filename);

% Convert Time column to seconds
rawTimes = string(data.Time);
rawTimes = replace(rawTimes, {'{','}'}, '');
timeParts = extractAfter(rawTimes, "0 days ");
sessionSeconds = seconds(duration(timeParts));

% Compute BrakePercent and ensure Throttle numeric
data.BrakePercent = double(strcmpi(data.Brake,'True')) * 100;
if iscell(data.Throttle)
    data.Throttle = str2double(string(data.Throttle));
end

%% Select Driver and Two Laps
driverID = 1;
idxDrv = data.DriverNumber == driverID;
availableLaps = unique(data.LapNumber(idxDrv));
fprintf('Driver %d available laps: %s\n', driverID, num2str(availableLaps'));
lap1 = input('Enter first lap number: ');
lap2 = input('Enter second lap number: ');
if ~all(ismember([lap1, lap2], availableLaps))
    error('One or both laps are invalid for this driver.');
end

%% Extract Lap Data Function
function [X,Y,t,th,sp,br,rp,ge,acc] = getLapData(data, sessionSeconds, drv, lap)
    idx = (data.DriverNumber == drv) & (data.LapNumber == lap);
    X  = data.X(idx);
    Y  = data.Y(idx);
    t  = sessionSeconds(idx);
    th = data.Throttle(idx);
    sp = data.Speed(idx);
    br = data.BrakePercent(idx);
    rp = data.RPM(idx);
    ge = data.nGear(idx);
    % Compute acceleration
    speed_mps = sp * 1000/3600;
    acc = [0; diff(speed_mps)./diff(t)];
end

% Get data for the two laps
[X1,Y1,t1,th1,sp1,br1,rp1,ge1,acc1] = getLapData(data, sessionSeconds, driverID, lap1);
[X2,Y2,t2,th2,sp2,br2,rp2,ge2,acc2] = getLapData(data, sessionSeconds, driverID, lap2);

%% Manual Sector Boundaries and Times (using first lap)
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
for s = 1:numSectors
    d = sqrt((X1 - sectorBoundaryPoints(s,1)).^2 + (Y1 - sectorBoundaryPoints(s,2)).^2);
    [~, idxC] = min(d);
    sectorTimes(s) = t1(idxC);
end
[sectorTimes, ord] = sort(sectorTimes);
sectorBoundaryPoints = sectorBoundaryPoints(ord,:);

%% Plot and Animate Comparison of Two Laps
figure('Name','Lap Comparison','NumberTitle','off');
tl = tiledlayout(3,4,'TileSpacing','compact','Padding','compact');

% Track Animation (spans 3 rows, 2 cols)
nexttile([3 2])
plot(X1,Y1,'b-','LineWidth',1); hold on
plot(X2,Y2,'r-','LineWidth',1);
plot(sectorBoundaryPoints(:,1),sectorBoundaryPoints(:,2),'go','MarkerSize',8,'MarkerFaceColor','g');
hCar1 = plot(X1(1),Y1(1),'bo','MarkerFaceColor','b','MarkerSize',10);
hCar2 = plot(X2(1),Y2(1),'ro','MarkerFaceColor','r','MarkerSize',10);
axis equal
ax = gca; ax.XTick = []; ax.YTick = [];
title(sprintf('Driver %d: Lap %d vs %d', driverID, lap1, lap2));
legend('Lap 1','Lap 2','Sectors','Start Lap1','Start Lap2');

drawLines = @(axHandle) arrayfun(@(x) xline(axHandle,x,'r-'), sectorTimes);

% Throttle
nexttile(3)
hT1 = plot(nan,nan,'b-'); hold on
hT2 = plot(nan,nan,'r-');
drawLines(gca); hold off
title('Throttle (%)'); xlabel('Time (s)'); ylabel('Throttle');
xlim([min([t1;t2]) max([t1;t2])]); ylim([0 100]); grid on

% Speed
nexttile(7)
hS1 = plot(nan,nan,'b-'); hold on
hS2 = plot(nan,nan,'r-');
drawLines(gca); hold off
title('Speed (km/h)'); xlabel('Time (s)'); ylabel('Speed');
xlim([min([t1;t2]) max([t1;t2])]); ylim([min([sp1;sp2]) max([sp1;sp2])]); grid on

% Brake
nexttile(11)
hB1 = plot(nan,nan,'b-'); hold on
hB2 = plot(nan,nan,'r-');
drawLines(gca); hold off
title('Brake (%)'); xlabel('Time (s)'); ylabel('Brake');
xlim([min([t1;t2]) max([t1;t2])]); ylim([0 100]); grid on

% Acceleration
nexttile(4)
hA1 = plot(nan,nan,'b-'); hold on
hA2 = plot(nan,nan,'r-');
drawLines(gca); hold off
title('Acceleration (m/s^2)'); xlabel('Time (s)'); ylabel('Accel');
xlim([min([t1;t2]) max([t1;t2])]); ylim([min([acc1;acc2]) max([acc1;acc2])]); grid on

% RPM
nexttile(8)
hR1 = plot(nan,nan,'b-'); hold on
hR2 = plot(nan,nan,'r-');
drawLines(gca); hold off
title('RPM'); xlabel('Time (s)'); ylabel('RPM');
xlim([min([t1;t2]) max([t1;t2])]); ylim([min([rp1;rp2]) max([rp1;rp2])]); grid on

% Gear
nexttile(12)
hG1 = plot(nan,nan,'b-'); hold on
hG2 = plot(nan,nan,'r-');
drawLines(gca); hold off
title('Gear'); xlabel('Time (s)'); ylabel('Gear');
xlim([min([t1;t2]) max([t1;t2])]); ylim([min([ge1;ge2]) max([ge1;ge2])]); grid on

% Animate Both Laps
nMax = max(length(X1), length(X2));
for i = 1:nMax
    if i <= length(X1)
        set(hCar1,'XData',X1(i),'YData',Y1(i));
        set(hT1,  'XData',t1(1:i),'YData',th1(1:i));
        set(hS1,  'XData',t1(1:i),'YData',sp1(1:i));
        set(hB1,  'XData',t1(1:i),'YData',br1(1:i));
        set(hA1,  'XData',t1(1:i),'YData',acc1(1:i));
        set(hR1,  'XData',t1(1:i),'YData',rp1(1:i));
        set(hG1,  'XData',t1(1:i),'YData',ge1(1:i));
    end
    if i <= length(X2)
        set(hCar2,'XData',X2(i),'YData',Y2(i));
        set(hT2,  'XData',t2(1:i),'YData',th2(1:i));
        set(hS2,  'XData',t2(1:i),'YData',sp2(1:i));
        set(hB2,  'XData',t2(1:i),'YData',br2(1:i));
        set(hA2,  'XData',t2(1:i),'YData',acc2(1:i));
        set(hR2,  'XData',t2(1:i),'YData',rp2(1:i));
        set(hG2,  'XData',t2(1:i),'YData',ge2(1:i));
    end
    drawnow; pause(0.000001);
end
