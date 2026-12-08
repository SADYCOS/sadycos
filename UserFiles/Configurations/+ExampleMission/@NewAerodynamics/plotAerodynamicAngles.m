function [t, alpha, beta] = plotAerodynamicAngles(obj, index)

arguments
    obj (1,1) ExampleMission.NewAerodynamics
    index (1,1) {mustBePositive} = 1
end

log = getElement(obj.simulation_outputs(index).logsout, "LogPlantOutput");
RB  = log.Values.PlantOutputs.RigidBody;

t    = RB.attitude_quaternion_BI.Time;
q_BI = toColumns(RB.attitude_quaternion_BI.Data, 4);
v_I  = toColumns(RB.velocity_BI_I__m_per_s.Data, 3);

alpha = zeros(1, numel(t));  beta = alpha;
for k = 1:numel(t)
    v_B = smu.unitQuat.att.transformVector(q_BI(:,k), v_I(:,k));
    alpha(k) = atan2d(v_B(3), v_B(1));
    beta(k)  = asind(v_B(2) / norm(v_B));
end

figure; plot(t, alpha, t, beta); grid on
legend('\alpha (Pitch)', '\beta (Gier)'); xlabel('Zeit [s]'); ylabel('Winkel [°]')
title('Anstell- und Schiebewinkel')
end

function M = toColumns(D, k)
    M = squeeze(D);
    if size(M,1) ~= k, M = M.'; end
end