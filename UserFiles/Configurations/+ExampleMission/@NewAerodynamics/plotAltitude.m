function [t, altitude__km] = plotAltitude(obj, index, earth_radius__m)
% plotAltitude - Plot the satellite altitude over time
%
%   [t, altitude__km] = plotAltitude(obj, index, earth_radius__m)
%
%   The altitude is computed as the distance from the Earth's center minus a
%   spherical Earth radius: h = |r_I| - R_E.
%
%   Inputs:
%   obj:             Configuration object after run()
%   index:           Index of the simulation output (default 1)
%   earth_radius__m: Reference Earth radius in m (default 6371e3, mean radius)
%
%   Outputs:
%   t:            Time vector [s]
%   altitude__km: Altitude [km]

arguments
    obj (1,1) ExampleMission.NewAerodynamics
    index (1,1) {mustBePositive} = 1
    earth_radius__m (1,1) {mustBePositive} = 6371e3
end

%% Read logged position
log = getElement(obj.simulation_outputs(index).logsout, "LogPlantOutput");
position = log.Values.PlantOutputs.RigidBody.position_BI_I__m;

t   = position.Time;
r_I = toColumns(position.Data, 3);

%% Compute altitude
altitude__km = (vecnorm(r_I, 2, 1) - earth_radius__m) / 1e3;

%% Plot
figure;
plot(t, altitude__km, 'LineWidth', 1);
applyFineGrid(gca, t, altitude__km, false);
xlabel('Time [s]');
ylabel('Altitude [km]');
title('Satellite Altitude');

end

function M = toColumns(D, k)
% Convert logged data to a k x N matrix (Simulink stores vectors as N x k or k x 1 x N)
    M = squeeze(D);
    if size(M,1) ~= k, M = M.'; end
end

function applyFineGrid(ax, t, data, symmetric)
% Fine ticks and grid: "nice" tick spacing on both axes plus minor ticks and grid.
% symmetric = true centers the y axis around zero.
    ax.XTick = t(1) : niceStep(t(end) - t(1), 20) : t(end);
    data = data(isfinite(data));
    if symmetric
        y_max = max(abs(data)) * 1.1;
        if y_max == 0, y_max = 1; end
        y_step = niceStep(2 * y_max, 20);
        y_max  = ceil(y_max / y_step) * y_step;
        y_low  = -y_max;
        y_high =  y_max;
    else
        margin = 0.05 * (max(data) - min(data));
        if margin == 0, margin = 1; end
        y_low  = min(data) - margin;
        y_high = max(data) + margin;
        y_step = niceStep(y_high - y_low, 20);
        y_low  = floor(y_low / y_step) * y_step;
        y_high = ceil(y_high / y_step) * y_step;
    end
    ylim(ax, [y_low, y_high]);
    ax.YTick = y_low : y_step : y_high;
    ax.XMinorTick = 'on';
    ax.YMinorTick = 'on';
    ax.XGrid = 'on';
    ax.YGrid = 'on';
    ax.XMinorGrid = 'on';
    ax.YMinorGrid = 'on';
end

function step = niceStep(range, max_ticks)
% Smallest "nice" tick spacing (1, 2, 2.5, 5 x 10^n) giving at most max_ticks intervals
    if range <= 0
        step = 1;
        return
    end
    candidates = [1, 2, 2.5, 5] .* 10.^floor(log10(range / max_ticks));
    candidates = [candidates, 10 * candidates];
    step = candidates(find(range ./ candidates <= max_ticks, 1));
end
