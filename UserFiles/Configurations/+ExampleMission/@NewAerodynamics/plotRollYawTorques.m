function [t, roll_torque__Nm, yaw_torque__Nm] = plotRollYawTorques(obj, index)
% plotRollYawTorques - Plot roll and yaw torques in the body frame
%
%   [t, roll_torque__Nm, yaw_torque__Nm] = plotRollYawTorques(obj, index)
%
%   Plots the aerodynamic torque and, if logged, the gravity gradient torque
%   about the body x axis (roll) and the body z axis (yaw) in two separate
%   figures.
%
%   Inputs:
%   obj:   Configuration object after run()
%   index: Index of the simulation output (default 1)
%
%   Outputs:
%   t:               Time vector [s]
%   roll_torque__Nm: Roll torques [Nm], row 1 aerodynamic, row 2 gravity gradient (if logged)
%   yaw_torque__Nm:  Yaw torques [Nm], row 1 aerodynamic, row 2 gravity gradient (if logged)

arguments
    obj (1,1) ExampleMission.NewAerodynamics
    index (1,1) {mustBePositive} = 1
end

%% Read logged torques
log = getElement(obj.simulation_outputs(index).logsout, "LogPlantDynamics");
torques = log.Values.Torques;

t = torques.aerodynamic_torque_B__Nm.Time;
aero_B = toColumns(torques.aerodynamic_torque_B__Nm.Data, 3);

roll_torque__Nm = aero_B(1,:);
yaw_torque__Nm  = aero_B(3,:);
legend_entries  = {'Aerodynamic'};

% Gravity gradient torque is only available if it is logged in the Torques bus
if isfield(torques, 'gravity_gradient_torque_BI_B__Nm')
    gravity_gradient_B = toColumns(torques.gravity_gradient_torque_BI_B__Nm.Data, 3);
    roll_torque__Nm = [roll_torque__Nm; gravity_gradient_B(1,:)];
    yaw_torque__Nm  = [yaw_torque__Nm;  gravity_gradient_B(3,:)];
    legend_entries{end+1} = 'Gravity gradient';
end

%% Figure 1: Roll torque (body x axis)
figure;
plot(t, roll_torque__Nm, 'LineWidth', 1);
applyFineGrid(gca, t, roll_torque__Nm(:), true);
xlabel('Time [s]');
ylabel('Roll torque M_x [Nm]');
title('Roll Torque (Body x Axis)');
legend(legend_entries);

%% Figure 2: Yaw torque (body z axis)
figure;
plot(t, yaw_torque__Nm, 'LineWidth', 1);
applyFineGrid(gca, t, yaw_torque__Nm(:), true);
xlabel('Time [s]');
ylabel('Yaw torque M_z [Nm]');
title('Yaw Torque (Body z Axis)');
legend(legend_entries);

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
