# GPS fitness tracker

**UC Davis · ENG 6 · Austin Phuong, Sherhan and Joaquin**

We built a MATLAB app that uses a phone’s GPS to track walks, runs and bike rides. I worked on the App Designer interface and helped connect the live GPS feed to the dashboard.

[Watch the team demo](https://youtu.be/uO8R0UzpwWE) · [Open the user guide](docs/user-guide.pdf) · [See the original proposal and mockup](docs/project-proposal.pdf)

## What we added

The project began with a live map, a timer and a plan to log runs. The final app includes all four stretch goals from our proposal.

| Feature | How it works in the final app |
|---|---|
| Workout history and achievements | **History** filters workouts by activity. **Achievements** shows the longest distance and highest average speed for each activity, with the dates. |
| Pause and resume | **Pause** stops sensor logging and the elapsed timer. **Resume** picks up from the accumulated active time. |
| Splits | **Split** adds the current elapsed time to a list, so you can mark a lap or landmark without ending the workout. |
| Activity modes | Choose **Walk**, **Run** or **Bike**. Each activity has its own records. |

## How the dashboard works

The [App Designer interface](app/fitnessTrackerApp.mlapp) uses separate timers for the clock, map and chart. The clock updates once per second. The map and chart request updates every half second. **Toggle** switches the route colors between speed and elevation, and the map adjusts its bounds as new points arrive.

[RunTracker.m](app/RunTracker.m) reads latitude, longitude, altitude and timestamps from MATLAB Mobile. It uses the haversine formula to estimate the distance between consecutive GPS samples. Dividing each distance by its time interval gives speed in meters per second. A repeated or decreasing timestamp contributes zero speed.

The live chart plots speed and elevation against time. The table shows mean speed, speed variation and elevation gain and loss. At the end of a workout, the app divides total distance by active time to calculate the average speed used for records.

[Browse the interface code on GitHub](source/fitnessTrackerApp.m) · This is a readable copy extracted from the App Designer file.

## Run the app

1. Download the [app folder](app/) and keep `fitnessTrackerApp.mlapp`, `RunTracker.m` and `logo.jpg` together. The app was saved in MATLAB R2025b.
2. Connect a phone through MATLAB Mobile, allow location access and make sure MATLAB can access the device through `mobiledev`.
3. Set MATLAB’s current folder to `app`, open `fitnessTrackerApp.mlapp` in App Designer and click **Run**. Wait for the map to load and the Pause button to become disabled.
4. Pick a mode and select **Start Run**. Try **Split**, **Pause**, **Resume** and **Toggle**. Select **End Run** after GPS samples arrive, then check **History** and **Achievements**.

The app creates `AllWorkouts.mat` locally after a workout with GPS samples. It stores workout summaries and split times. The repository excludes that file so each person starts with an empty history.

The team used ChatGPT to help write portions of the code, as noted in the original guide.

[Back to portfolio](../README.md)
