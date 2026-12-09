function [t, mean_altitude__km, semi_major_axis__m] = plotMeanAltitude(obj, index, earth_radius__m)
% plotMeanAltitude - Plot the mean altitude derived from the semi-major axis
%
%   [t, mean_altitude__km, semi_major_axis__m] = plotMeanAltitude(obj, index, earth_radius__m)
%
%   The semi-major axis is computed from the specific orbital energy
%       E = v^2/2 + U(r),   a = -GM / (2 E)
%   where U includes the J2 term of the geopotential if it is part of the
%   gravity model used in the simulation:
%       U = -GM/r * (1 - J2/2 * (R/r)^2 * (3 sin^2(phi) - 1))
%   Unlike the instantaneous altitude, the semi-major axis does not show the
%   oscillations caused by a slightly eccentric orbit. Its decrease is a direct
%   measure of the orbital energy removed by drag.
%
%   Remaining small fluctuations (order 0.1 km) result from gravity terms
%   that are not included in U (J3, tesseral terms, Earth rotation).
%
%   Inputs:
%   obj:             Configuration object after run()
%   index:           Index of the simulation output (default 1)
%   earth_radius__m: Reference Earth radius in m for the altitude (default 6371e3, mean radius)
%
%   Outputs:
%   t:                  Time vector [s]
%   mean_altitude__km:  Mean altitude a - R_E [km]
%   semi_major_axis__m: Semi-major axis a [m]

arguments
    obj (1,1) ExampleMission.NewAerodynamics
    index (1,1) {mustBePositive} = 1
    earth_radius__m (1,1) {mustBePositive} = 6371e3
end

%% Gravity model constants as used in the simulation
geopotential = obj.parameters_cells{min(index, numel(obj.parameters_cells))} ...
                   .Environment.SphericalHarmonicsGeopotential;
GM  = geopotential.reference_earth_gravity_constant__m3_per_s2;
R   = geopotential.reference_radius__m;
C   = geopotential.DenormCoeffs.C;
if size(C, 1) >= 3
    J2 = -C(3, 1);      % degree 2 included in the simulation
else
    J2 = 0;             % point mass (max degree 1)
end

%% Read logged position and velocity
log = getElement(obj.simulation_outputs(index).logsout, "LogPlantOutput");
RB  = log.Values.PlantOutputs.RigidBody;

t   = RB.position_BI_I__m.Time;
r_I = toColumns(RB.position_BI_I__m.Data, 3);
v_I = toColumns(RB.velocity_BI_I__m_per_s.Data, 3);

%% Compute semi-major axis from specific orbital energy
r = vecnorm(r_I, 2, 1);
v = vecnorm(v_I, 2, 1);
sin_latitude = r_I(3,:) ./ r;       % Earth rotates about the inertial z axis

potential = -GM ./ r .* (1 - J2/2 .* (R ./ r).^2 .* (3 * sin_latitude.^2 - 1));
specific_energy = v.^2 / 2 + potential;

semi_major_axis__m = -GM ./ (2 * specific_energy);
mean_altitude__km  = (semi_major_axis__m - earth_radius__m) / 1e3;
altitude__km       = (r - earth_radius__m) / 1e3;

%% Plot
figure;
plot(t, mean_altitude__km, 'LineWidth', 1.5);
hold on;
plot(t, altitude__km, ':', 'LineWidth', 1);
hold off;
applyFineGrid(gca, t, [mean_altitude__km, altitude__km], false);
xlabel('Time [s]');
ylabel('Altitude [km]');
title('Mean Altitude (Semi-Major Axis)');
legend('Mean altitude a - R_E', 'Instantaneous altitude |r| - R_E', 'Location', 'best');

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
