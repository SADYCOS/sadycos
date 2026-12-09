function [t, alpha, beta] = plotAerodynamicAngles(obj, index)
% plotAerodynamicAngles - Plot angle of attack (pitch) and sideslip angle (yaw)
%
%   [t, alpha, beta] = plotAerodynamicAngles(obj, index)
%
%   The flow angles are computed from the body-frame velocity relative to
%   the inertial frame (no wind):
%       alpha = atan2(v_B,z, v_B,x)       angle of attack (pitch)
%       beta  = asin(v_B,y / |v_B|)       sideslip angle (yaw)
%
%   Inputs:
%   obj:   Configuration object after run()
%   index: Index of the simulation output (default 1)
%
%   Outputs:
%   t:     Time vector [s]
%   alpha: Angle of attack [deg]
%   beta:  Sideslip angle [deg]

arguments
    obj (1,1) ExampleMission.NewAerodynamics
    index (1,1) {mustBePositive} = 1
end

%% Read logged states
log = getElement(obj.simulation_outputs(index).logsout, "LogPlantOutput");
RB  = log.Values.PlantOutputs.RigidBody;

t    = RB.attitude_quaternion_BI.Time;
q_BI = toColumns(RB.attitude_quaternion_BI.Data, 4);
v_I  = toColumns(RB.velocity_BI_I__m_per_s.Data, 3);

%% Compute flow angles
alpha = zeros(1, numel(t));
beta  = alpha;
for k = 1:numel(t)
    % Velocity expressed in body frame
    v_B = smu.unitQuat.att.transformVector(q_BI(:,k), v_I(:,k));
    alpha(k) = atan2d(v_B(3), v_B(1));
    beta(k)  = asind(v_B(2) / norm(v_B));
end

%% Figure 1: Angle of attack (pitch)
figure;
plot(t, alpha, 'LineWidth', 1);
applyFineGrid(gca, t, alpha, true);
xlabel('Time [s]');
ylabel('Angle of attack \alpha [deg]');
title('Pitch: Angle of Attack');

%% Figure 2: Sideslip angle (yaw)
figure;
plot(t, beta, 'LineWidth', 1);
applyFineGrid(gca, t, beta, true);
xlabel('Time [s]');
ylabel('Sideslip angle \beta [deg]');
title('Yaw: Sideslip Angle');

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
