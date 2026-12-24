classdef RunTracker < handle
%{
Portions of code for this project were written by ChatGPT
%}
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\PUBLICPROPERTIES
    properties (Access = public)
        lat = []
        lon = []
        alt = []
        ts  = []

        logging = false
        paused  = false

        mode = "run"

        splits = double.empty(0,1)

        startTime
        lastResumeTime
        elapsedTime = 0
        mobileDev
    end

%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\PRIVATEPROPERTIES   
    properties (Access = private)
        
    end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\CONSTANTS
    properties (Constant)
        DatabaseFile = "AllWorkouts.mat"
    end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\METHODS
    methods
        %constructor
        function obj = RunTracker()

            obj.mobileDev = mobiledev;

            %enable GPS sensor
            obj.mobileDev.PositionSensorEnabled = 1;

            %clear logs
            try
                discardlogs(obj.mobileDev);
            catch 
            end
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\STARTRUN
        function startRun(obj)

            %reset everything
            obj.lat = [];
            obj.lon = [];
            obj.ts  = [];
            obj.alt = [];
            obj.splits = [];
            obj.elapsedTime = 0;

            try
                discardlogs(obj.mobileDev);
            catch
            end
            %start logging
            obj.mobileDev.Logging = 1;

            obj.logging = true;
            obj.paused = false;

            obj.startTime = tic;
            obj.lastResumeTime = tic; 
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\PAUSE
function pauseRun(obj)
            if obj.logging && ~obj.paused
                obj.elapsedTime = obj.elapsedTime + toc(obj.lastResumeTime);
                obj.paused = true;
                obj.mobileDev.Logging = 0;
            end
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\PLAY
        function resumeRun(obj)
            if obj.logging && obj.paused
                obj.paused = false;
                obj.mobileDev.Logging = 1;
                obj.lastResumeTime = tic;
            end
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\SPLIT
        function split(obj)
            t = obj.getElapsedTime();
            obj.splits(end+1) = t;
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\ELAPSEDTIMEFORSPLITS/PAUSE/RESUME
        function t = getElapsedTime(obj)
            if obj.paused
                t = obj.elapsedTime;
            else
                t = obj.elapsedTime + toc(obj.lastResumeTime);
            end
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\ENDRUN
        function stopRun(obj)

            if ~obj.logging
                return;
            end

            obj.mobileDev.Logging = 0;
            obj.logging = false;

            %grab GPS data
            [lat, lon, ts, ~, ~, alt] = poslog(obj.mobileDev);

            obj.lat = lat;
            obj.lon = lon;
            obj.ts  = ts;
            obj.alt = alt;

            if isempty(ts)
                return;
            end

            speed = obj.computeSpeed(lat, lon, ts);

            %compute distance by summation of v*dt
            dt = diff([0; ts]);
            distance = sum(speed .* dt);

            totalTime = obj.getElapsedTime();
            avgSpeed = distance / max(totalTime, 1e-9);
            elevGain = sum(max(0, diff(alt)));

            workout = struct( ...
                "mode", obj.mode, ...
                "date", datestr(now), ...
                "distance", distance, ...
                "time", totalTime, ...
                "avgSpeed", avgSpeed, ...
                "elevGain", elevGain, ...
                "splits", obj.splits ...
            );

            if isfile(obj.DatabaseFile)
                S = load(obj.DatabaseFile, "Workouts");
                Workouts = S.Workouts;
            else
                Workouts = {};
            end

            Workouts{end+1} = workout;

            save(obj.DatabaseFile, "Workouts");
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\SPEED
        function speed = computeSpeed(~, lat, lon, t)
            n = numel(t);
            speed = zeros(n,1);
            if n < 2
                return;
            end

            R = 6371000; %radius of earth

            %to radians
            phi1 = deg2rad(lat(1:end-1));
            phi2 = deg2rad(lat(2:end));
            dphi = phi2 - phi1;
            lam1 = deg2rad(lon(1:end-1));
            lam2 = deg2rad(lon(2:end));
            dlam = lam2 - lam1;

            %haversine
            a = sin(dphi/2).^2 + cos(phi1).*cos(phi2).*sin(dlam/2).^2;
            c = 2 * atan2(sqrt(a), sqrt(1 - a));
            d = R * c; %distances between points

            dt = diff(t);       
            dt(dt <= 0) = NaN;  

            v = d ./ dt;
            v(~isfinite(v)) = 0;

            speed = [0; v(:)];
        end
    end
end
