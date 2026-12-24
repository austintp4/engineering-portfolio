classdef fitnessTrackerApp < matlab.apps.AppBase

    % Properties that correspond to app components
    properties (Access = public)
        UIFigure            matlab.ui.Figure
        TabGroup            matlab.ui.container.TabGroup
        Tab                 matlab.ui.container.Tab
        UITable3            matlab.ui.control.Table
        Image               matlab.ui.control.Image
        SplitsListBox       matlab.ui.control.ListBox
        SplitsListBoxLabel  matlab.ui.control.Label
        ColorByLabel        matlab.ui.control.Label
        AchievementsButton  matlab.ui.control.Button
        Colorby1Label       matlab.ui.control.Label
        ModeDropDown        matlab.ui.control.DropDown
        ModeDropDownLabel   matlab.ui.control.Label
        TimerLabel          matlab.ui.control.Label
        ToggleButton        matlab.ui.control.Button
        SplitButton         matlab.ui.control.Button
        PauseButton         matlab.ui.control.Button
        HistoryButton       matlab.ui.control.Button
        MapPanel            matlab.ui.container.Panel
        StartRunButton      matlab.ui.control.Button
        SEAxes              matlab.ui.control.UIAxes
        RecordsTab          matlab.ui.container.Tab
        HistoryTable        matlab.ui.control.Table
        BackButton          matlab.ui.control.Button
        AchievementsTab     matlab.ui.container.Tab
        BackButton_2        matlab.ui.control.Button
        AchievementsTable   matlab.ui.control.Table
    end

    
    properties (Access = private)
        Tracker     RunTracker
        TimerObj    timer
        MapTimer    timer
        GraphTimer  timer
        GeoAx       matlab.graphics.axis.GeographicAxes
    end
    
    methods (Access = public)
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\TIMER
        function updateTimerLabel(app)
            if app.Tracker.logging
                t = app.Tracker.getElapsedTime();
                app.TimerLabel.Text = datestr(seconds(t),"HH:MM:SS");
            end
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\MAP
        function updateMap(app)

            if ~app.Tracker.logging || app.Tracker.paused
                return;
            end

            [lat, lon, t, ~, ~, alt] = poslog(app.Tracker.mobileDev);

            if isempty(lat)
                return;
            end

            app.Tracker.lat = lat;
            app.Tracker.lon = lon;
            app.Tracker.alt = alt;
            app.Tracker.ts = t;

            %get speed for coloring
            speed = app.Tracker.computeSpeed(lat, lon, t);

            %color based on toggle mode
            if app.ToggleButton.UserData == "speed"
                colorValues = speed;
            else
                colorValues = alt;
            end

            %draw map points
            cla(app.GeoAx);
            geoscatter(app.GeoAx, lat, lon, 20, colorValues, "filled");

            %auto-resize
            try
                pad = 0.0003;
                geolimits(app.GeoAx, ...
                    [min(lat)-pad, max(lat)+pad], ...
                    [min(lon)-pad, max(lon)+pad]);
            catch
            end
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\GRAPH
        function updateGraph(app)
            if isempty(app.Tracker.ts)
                return;
            end
            speed = app.Tracker.computeSpeed(app.Tracker.lat, app.Tracker.lon, app.Tracker.ts);

            cla(app.SEAxes);
            %plot speed
            yyaxis(app.SEAxes,"left");
            plot(app.SEAxes, app.Tracker.ts, speed, "b", "LineWidth",1.4);
            ylabel(app.SEAxes,"Speed (m/s)");

            %plot elevation
            yyaxis(app.SEAxes,"right");
            plot(app.SEAxes, app.Tracker.ts, app.Tracker.alt, "r", "LineWidth",1.4);
            ylabel(app.SEAxes,"Elevation (m)");

            title(app.SEAxes,"Speed + Elevation");
            app.updateStatsTable();
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\HISTORY
        function updateHistoryTab(app)
            %get file
            file = "AllWorkouts.mat";
            if ~isfile(file)
                app.HistoryTable.Data = {};
                return;
            end
            S = load(file,"Workouts");
            W = S.Workouts;

            %get mode
            mode = lower(app.ModeDropDown.Value);
            W = W(cellfun(@(w) strcmpi(w.mode, mode), W));

            %display workouts for that mode
            rows = cell(length(W), 5);
            for i = 1:length(W)
                rows{i,1} = W{i}.date;
                rows{i,2} = W{i}.distance;
                rows{i,3} = W{i}.time;
                rows{i,4} = W{i}.avgSpeed;
                rows{i,5} = W{i}.elevGain;
            end

            app.HistoryTable.Data = rows;
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\ACHIEVEMENTS
        function updateAchievementsTab(app)

            file = "AllWorkouts.mat";

            if ~isfile(file)
                app.AchievementsTable.Data = {};
                return;
            end
            %get file
            S = load(file,"Workouts");
            W = S.Workouts;

            modes = ["walk","run","bike"];
            labels = ["Walk","Run","Bike"];

            result = {};
            %go through each mode and find fastest and longest
            for k = 1:3
                mk = modes(k);
                subset = W(cellfun(@(w) strcmpi(w.mode, mk), W));
                if isempty(subset)
                    continue;
                end
                dists = cellfun(@(w) w.distance, subset);
                speeds = cellfun(@(w) w.avgSpeed, subset);

                [maxDist, iLongest] = max(dists);
                [maxSpeed, iFastest] = max(speeds);

                result(end+1,:) = {char(labels(k) + " Longest"), maxDist, char(subset{iLongest}.date)};
                result(end+1,:) = {char(labels(k) + " Fastest"), maxSpeed, char(subset{iFastest}.date)};
            end

            app.AchievementsTable.Data = result;
        end
%\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\STATS-TABLE
        function updateStatsTable(app)

            if isempty(app.Tracker.ts)
                return;
            end
            
            %get speed to put in table
            speed = app.Tracker.computeSpeed(app.Tracker.lat, app.Tracker.lon, app.Tracker.ts);
            %get elevation gain/loss to put in table
            alt = app.Tracker.alt;
            if isempty(alt)
                elevGain = 0;
                elevLoss = 0;
            else
                dAlt = diff(alt);
                elevGain = sum(dAlt(dAlt > 0));
                elevLoss = abs(sum(dAlt(dAlt < 0)));
            end

            app.UITable3.Data = {
                'Mean Speed (m/s)',    mean(speed);
                'Std Speed (m/s)',     std(speed);
                'Elevation Gain (m)',  elevGain;
                'Elevation Loss (m)',  elevLoss
            };
        end
  %////////////////////////////////////////////////////////////////////////END
    end
    

    % Callbacks that handle component events
    methods (Access = private)

        % Code that executes after component creation
        function startupFcn(app)
            app.Tracker = RunTracker;

            %create geoaxes
            app.GeoAx = geoaxes(app.MapPanel)
            geoplot(app.GeoAx, 0,0)
            title(app.GeoAx,"Live Map");
    

            %mode dropdown
            app.ModeDropDown.Items = ["Walk","Run","Bike"];
            app.ModeDropDown.Value = "Walk";

            %create timers
            app.TimerObj = timer( ...
                "ExecutionMode","fixedSpacing", ...
                "Period",1, ...   %<- updates every second
                "BusyMode","drop", ...
                "TimerFcn", @(~,~) app.updateTimerLabel());

            app.MapTimer = timer( ...
                "ExecutionMode","fixedSpacing", ...
                "Period",0.5, ...
                "BusyMode","drop", ...
                "TimerFcn", @(~,~) app.updateMap());

            app.GraphTimer = timer( ...
                "ExecutionMode","fixedSpacing", ...
                "Period",0.5, ...
                "BusyMode","drop", ...
                "TimerFcn", @(~,~) app.updateGraph());

            app.PauseButton.Enable = "off";
            app.SplitButton.Enable = "off";

            app.SplitsListBox.Items = {};

            app.ToggleButton.UserData = "speed";
            

        end

        % Button pushed function: PauseButton
        function PauseButtonPushed(app, event)
            if app.Tracker.paused
                app.Tracker.resumeRun();
                start(app.TimerObj);
                app.PauseButton.Text = "Pause";
            else
                app.Tracker.pauseRun();
                stop(app.TimerObj);
                app.PauseButton.Text = "Resume";
            end
        end

        % Button pushed function: SplitButton
        function SplitButtonPushed(app, event)
            app.Tracker.split();

            lapTime = app.Tracker.splits(end);
            formatted = datestr(seconds(lapTime),"HH:MM:SS");

            items = app.SplitsListBox.Items;
            items{end+1} = formatted;
            app.SplitsListBox.Items = items;
        end

        % Button pushed function: ToggleButton
        function ToggleButtonPushed(app, event)
            if app.ToggleButton.UserData == "speed"
                app.ToggleButton.UserData = "elevation";
                app.ColorByLabel.Text = "Elevation";
            else
                app.ToggleButton.UserData = "speed";
                app.ColorByLabel.Text = "Speed";
            end
        end

        % Button pushed function: HistoryButton
        function HistoryButtonPushed(app, event)
            app.TabGroup.SelectedTab = app.RecordsTab;
        end

        % Button pushed function: AchievementsButton
        function AchievementsButtonPushed(app, event)
            app.TabGroup.SelectedTab = app.AchievementsTab;
        end

        % Value changed function: ModeDropDown
        function ModeDropDownValueChanged(app, event)
            app.updateHistoryTab();
            
        end

        % Button pushed function: BackButton
        function BackButtonPushed(app, event)
            app.TabGroup.SelectedTab = app.Tab;
        end

        % Callback function
        function ModeDropDown_2ValueChanged(app, event)
            mode = app.ModeDropDown_2.Value;

            switch mode
                case "Walk"
                    fname = "walkRuns.mat";
                case "Run"
                    fname = "runRuns.mat";
                case "Bike"
                    fname = "bikeRuns.mat";
            end

            if isfile(fname)
                load(fname,"Runs");
                app.HistoryTable.Data = Runs;
            else
                app.HistoryTable.Data = {};

            end
            app.updateHistoryTab();
        end

        % Button pushed function: BackButton_2
        function BackButton_2Pushed(app, event)
            app.TabGroup.SelectedTab = app.Tab;
        end

        % Button pushed function: StartRunButton
        function StartRunButtonPushed(app, event)
         if strcmpi(strtrim(char(app.StartRunButton.Text)), "Start Run")
            %Switch button
            app.StartRunButton.Text = "End Run";
            app.Tracker.mode = lower(app.ModeDropDown.Value);

            app.Tracker.startRun();
            start(app.TimerObj);
            start(app.MapTimer);
            start(app.GraphTimer);

            app.PauseButton.Enable = "on";
            app.SplitButton.Enable = "on";
            app.SplitsListBox.Items = {};

        else
            %end run
            app.StartRunButton.Text = "Start Run";

            stop(app.TimerObj);
            stop(app.MapTimer);
            stop(app.GraphTimer);
            app.Tracker.stopRun();
            
            %update tabs
            app.updateHistoryTab();
            app.updateAchievementsTab();
            
            %clear axes
            cla(app.GeoAx);
            cla(app.SEAxes);

            app.PauseButton.Enable = "off";
            app.SplitButton.Enable = "off";
            app.PauseButton.Text = "Pause";
        end
        end
    end

    % Component initialization
    methods (Access = private)

        % Create UIFigure and components
        function createComponents(app)

            % Get the file path for locating images
            pathToMLAPP = fileparts(mfilename('fullpath'));

            % Create UIFigure and hide until all components are created
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Position = [100 100 640 480];
            app.UIFigure.Name = 'MATLAB App';

            % Create TabGroup
            app.TabGroup = uitabgroup(app.UIFigure);
            app.TabGroup.Position = [1 1 640 480];

            % Create Tab
            app.Tab = uitab(app.TabGroup);
            app.Tab.Title = 'Tab';
            app.Tab.BackgroundColor = [0 0 0];

            % Create SEAxes
            app.SEAxes = uiaxes(app.Tab);
            title(app.SEAxes, 'Speed/Elevation')
            xlabel(app.SEAxes, 'Time(s)')
            ylabel(app.SEAxes, 'Speed/Elevation')
            zlabel(app.SEAxes, 'Z')
            app.SEAxes.Position = [414 11 216 172];

            % Create StartRunButton
            app.StartRunButton = uibutton(app.Tab, 'push');
            app.StartRunButton.ButtonPushedFcn = createCallbackFcn(app, @StartRunButtonPushed, true);
            app.StartRunButton.Position = [22 424 100 22];
            app.StartRunButton.Text = 'Start Run';

            % Create MapPanel
            app.MapPanel = uipanel(app.Tab);
            app.MapPanel.Title = 'Map';
            app.MapPanel.Position = [22 40 385 305];

            % Create HistoryButton
            app.HistoryButton = uibutton(app.Tab, 'push');
            app.HistoryButton.ButtonPushedFcn = createCallbackFcn(app, @HistoryButtonPushed, true);
            app.HistoryButton.Position = [522 422 100 22];
            app.HistoryButton.Text = 'History';

            % Create PauseButton
            app.PauseButton = uibutton(app.Tab, 'push');
            app.PauseButton.ButtonPushedFcn = createCallbackFcn(app, @PauseButtonPushed, true);
            app.PauseButton.Position = [22 392 100 22];
            app.PauseButton.Text = 'Pause';

            % Create SplitButton
            app.SplitButton = uibutton(app.Tab, 'push');
            app.SplitButton.ButtonPushedFcn = createCallbackFcn(app, @SplitButtonPushed, true);
            app.SplitButton.Position = [190 392 100 22];
            app.SplitButton.Text = 'Split';

            % Create ToggleButton
            app.ToggleButton = uibutton(app.Tab, 'push');
            app.ToggleButton.ButtonPushedFcn = createCallbackFcn(app, @ToggleButtonPushed, true);
            app.ToggleButton.Position = [54 11 100 22];
            app.ToggleButton.Text = 'Toggle';

            % Create TimerLabel
            app.TimerLabel = uilabel(app.Tab);
            app.TimerLabel.FontSize = 24;
            app.TimerLabel.Position = [25 344 103 60];
            app.TimerLabel.Text = '00:00:00';

            % Create ModeDropDownLabel
            app.ModeDropDownLabel = uilabel(app.Tab);
            app.ModeDropDownLabel.HorizontalAlignment = 'right';
            app.ModeDropDownLabel.Position = [136 422 39 22];
            app.ModeDropDownLabel.Text = 'Mode:';

            % Create ModeDropDown
            app.ModeDropDown = uidropdown(app.Tab);
            app.ModeDropDown.Items = {'Walk', 'Run', 'Bike', ''};
            app.ModeDropDown.ValueChangedFcn = createCallbackFcn(app, @ModeDropDownValueChanged, true);
            app.ModeDropDown.Position = [190 422 100 22];
            app.ModeDropDown.Value = 'Walk';

            % Create Colorby1Label
            app.Colorby1Label = uilabel(app.Tab);
            app.Colorby1Label.Position = [163 11 54 22];
            app.Colorby1Label.Text = 'Color by:';

            % Create AchievementsButton
            app.AchievementsButton = uibutton(app.Tab, 'push');
            app.AchievementsButton.ButtonPushedFcn = createCallbackFcn(app, @AchievementsButtonPushed, true);
            app.AchievementsButton.Position = [522 392 100 22];
            app.AchievementsButton.Text = 'Achievements';

            % Create ColorByLabel
            app.ColorByLabel = uilabel(app.Tab);
            app.ColorByLabel.Position = [216 11 153 22];
            app.ColorByLabel.Text = 'Speed';

            % Create SplitsListBoxLabel
            app.SplitsListBoxLabel = uilabel(app.Tab);
            app.SplitsListBoxLabel.HorizontalAlignment = 'right';
            app.SplitsListBoxLabel.Position = [301 422 35 22];
            app.SplitsListBoxLabel.Text = 'Splits';

            % Create SplitsListBox
            app.SplitsListBox = uilistbox(app.Tab);
            app.SplitsListBox.Items = {'00:00:00'};
            app.SplitsListBox.Position = [346 356 61 90];
            app.SplitsListBox.Value = '00:00:00';

            % Create Image
            app.Image = uiimage(app.Tab);
            app.Image.Position = [415 353 100 100];
            app.Image.ImageSource = fullfile(pathToMLAPP, 'logo.jpg');

            % Create UITable3
            app.UITable3 = uitable(app.Tab);
            app.UITable3.ColumnName = {'Type'; 'Value'};
            app.UITable3.RowName = {};
            app.UITable3.Position = [415 192 207 165];

            % Create RecordsTab
            app.RecordsTab = uitab(app.TabGroup);
            app.RecordsTab.Title = 'Records';
            app.RecordsTab.BackgroundColor = [0 0 0];

            % Create BackButton
            app.BackButton = uibutton(app.RecordsTab, 'push');
            app.BackButton.ButtonPushedFcn = createCallbackFcn(app, @BackButtonPushed, true);
            app.BackButton.Position = [514 19 100 22];
            app.BackButton.Text = 'Back';

            % Create HistoryTable
            app.HistoryTable = uitable(app.RecordsTab);
            app.HistoryTable.ColumnName = {'Date'; 'Distance'; 'Time'; 'Speed'; 'Elevation Gain'};
            app.HistoryTable.RowName = {};
            app.HistoryTable.Position = [22 53 600 391];

            % Create AchievementsTab
            app.AchievementsTab = uitab(app.TabGroup);
            app.AchievementsTab.Title = 'Achievements';
            app.AchievementsTab.BackgroundColor = [0 0 0];

            % Create AchievementsTable
            app.AchievementsTable = uitable(app.AchievementsTab);
            app.AchievementsTable.ColumnName = {'Type'; 'Value'; 'Date'};
            app.AchievementsTable.RowName = {};
            app.AchievementsTable.Position = [22 53 600 391];

            % Create BackButton_2
            app.BackButton_2 = uibutton(app.AchievementsTab, 'push');
            app.BackButton_2.ButtonPushedFcn = createCallbackFcn(app, @BackButton_2Pushed, true);
            app.BackButton_2.Position = [514 19 100 22];
            app.BackButton_2.Text = 'Back';

            % Show the figure after all components are created
            app.UIFigure.Visible = 'on';
        end
    end

    % App creation and deletion
    methods (Access = public)

        % Construct app
        function app = fitnessTrackerApp

            % Create UIFigure and components
            createComponents(app)

            % Register the app with App Designer
            registerApp(app, app.UIFigure)

            % Execute the startup function
            runStartupFcn(app, @startupFcn)

            if nargout == 0
                clear app
            end
        end

        % Code that executes before app deletion
        function delete(app)

            % Delete UIFigure when app is deleted
            delete(app.UIFigure)
        end
    end
end