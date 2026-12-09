function parameters_cells = configureParameters()

%% General Parameters

% Simulation Duration
simulation_duration__s = 6000;

% Simulation Mode
simulation_mode = "normal";

% Pacing
enable_pacing = false;
pacing_rate = 1;

% Send Simulation Data
enable_send_sim_data = false;

% Stop Criterion
enable_stop_criterion = false;


% Subsystem-Specific Parameters

% States
% Plant
gravitational_parameter_Earth = 3.986004e14;

InitialPlantStates.RigidBody.position_BI_I__m = [6.671e6;0;0]; % 300km
InitialPlantStates.RigidBody.velocity_BI_I__m_per_s = [0;sqrt(gravitational_parameter_Earth/6.671e6);0];
% Initial attitude: Cuboid_new.obj has its long axis along body x (x in [-4, 1] m),
% front face (Stirnflaeche) at x = +1 m with normal +x_B.
% Step 1: Tangential frame T (x_T = flight direction, y_T = -orbit normal,
%         z_T = x_T x y_T, i.e. nadir for a circular orbit). This is also the
%         reference frame of the GNC controller (see DefaultConfiguration/gncAlgorithms.m).
% Step 2: Yaw about z_T by yaw_angle__rad, then pitch about the new y axis
%         by pitch_angle__rad (Euler 3-2-1). Positive pitch = nose up.
%         Resulting flow angles: alpha = pitch_angle, beta = -yaw_angle.
yaw_angle__rad   = deg2rad(0);
pitch_angle__rad = deg2rad(5);
attitude_quaternion_TI = smu.frames.rotationInertialToTangential( ...
                            InitialPlantStates.RigidBody.position_BI_I__m, ...
                            InitialPlantStates.RigidBody.velocity_BI_I__m_per_s);
attitude_quaternion_YT = smu.unitQuat.rot.fromAxisAngle([0;0;1], yaw_angle__rad);
attitude_quaternion_BY = smu.unitQuat.rot.fromAxisAngle([0;1;0], pitch_angle__rad);
attitude_quaternion_BT = smu.unitQuat.att.composition(attitude_quaternion_BY, attitude_quaternion_YT);
InitialPlantStates.RigidBody.attitude_quaternion_BI = ...
    smu.unitQuat.att.composition(attitude_quaternion_BT, attitude_quaternion_TI);
% = [0.519054; -0.523604; -0.475625; 0.479794] for the orbit above (yaw 0.5 deg, pitch 5 deg)
orbit_rate_I__rad_per_s = cross(InitialPlantStates.RigidBody.position_BI_I__m, ... % calculate the angular velocity from the initial position and velocity
                                InitialPlantStates.RigidBody.velocity_BI_I__m_per_s) ...
                          / norm(InitialPlantStates.RigidBody.position_BI_I__m)^2;
InitialPlantStates.RigidBody.angular_velocity_BI_B__rad_per_s = ...
    smu.unitQuat.att.transformVector(InitialPlantStates.RigidBody.attitude_quaternion_BI, ...
                                     orbit_rate_I__rad_per_s); % transform the angular velocity from the inertial frame to the body frame
InitialPlantStates.ReactionWheels.angular_velocities__rad_per_s = zeros(3,1); % 100 * ones(3,1);

% Sample Times
% Sensors
sensors_sample_time_parameter__s = [0.1, 0];

% GNC Algorithms
gnc_algorithms_sample_time_parameter__s = [0.1, 0];

% Use helper class to prepare Parameters structure
parameter_creator = ParameterCreator(InitialPlantStates, ...
                                    enable_plant_feedthrough = true, ...
                                    sensors_sample_time_parameter__s = sensors_sample_time_parameter__s, ...
                                    gnc_algorithms_sample_time_parameter__s = gnc_algorithms_sample_time_parameter__s, ...
                                    simulation_duration__s = simulation_duration__s, ...
                                    simulation_mode = simulation_mode, ...
                                    enable_pacing = enable_pacing, ...
                                    pacing_rate = pacing_rate, ...
                                    enable_send_sim_data = enable_send_sim_data, ...
                                    enable_stop_criterion = enable_stop_criterion);


% Delays
% GNC Algorithms
gnc_delay = 1;
InitialActuatorCommands.ReactionWheels.torque_commands__N_m = zeros(3,1);
InitialActuatorCommands.MagneticTorquers.magnetic_dipole_moment_commands__A_m2 = zeros(3,1);

parameter_creator.activateDelay("GncAlgorithms", gnc_delay, InitialActuatorCommands);

%% Model-Specific Parameters

% Environment Models

% Common
mjd0 = smu.time.modifiedJulianDateFromCalDat(2025, 02, 25.5);

% Time
parameter_creator.addModel("Environment", ModifiedJulianDate(mjd0))

% Atmosphere
parameter_creator.addModel("Environment", Nrlmsise00(mjd0, simulation_duration__s, true(24,1), 1e-2));

% Gravitational Field
gravitationalField_max_Degree = 3;
parameter_creator.addModel("Environment", SphericalHarmonicsGeopotential(gravitationalField_max_Degree));

% Magnetic Field
magnetic_field_max_degree = 2;
parameter_creator.addModel("Environment", Igrf(mjd0, simulation_duration__s, magnetic_field_max_degree));

% Plant Models

% New Aerodynamics Model
% Get absolute path of this file's folder
% [this_folder,~,~] = fileparts(mfilename("fullpath"));
% obj_file_path = {fullfile(this_folder, "obj_files", "cuboid_sat_12.obj")};
% obj_file_path = {fullfile("Core", "external_namespaces", "vleo-aerodynamics-tool", "matlab", "examples", "geometries", "shuttlecock_15k.obj")};
obj_file_path = {fullfile("UserFiles", "Configurations", "+ExampleMission", "@NewAerodynamics", "obj_files", "Cuboid_new.obj")};
surface_temperature__K = 300;
surface_energy_accommodation_coefficient = 0.9;
temperature_ratio_method = 1;
shading_algorithm = 1;
shading_resolution = 800; % screen resolution
num_pixel = 800; % number of pixels for pixel calculator
calculation_method = 1; % 1 = use pixel calculator; 0 = use hybrid calculator
LogLevel = {"warn"};
parameter_creator.addModel("Plant", NewVleoAerodynamics(obj_file_path, ...
                                                    surface_temperature__K, ...
                                                    surface_energy_accommodation_coefficient, ...
                                                    temperature_ratio_method, ...
                                                    shading_algorithm, ...
                                                    shading_resolution, ...
                                                    num_pixel, ...
                                                    calculation_method, ...
                                                    LogLevel));

% Reaction Wheels
reaction_wheels_spin_directions_B = eye(3);
reaction_wheels_inertias__kg_m2 = 1E-4 * ones(3,1);
reaction_wheels_friction_coefficients__N_m_s_per_rad = zeros(3,1);
reaction_wheels_maximum_torques__N_m = 1e-3 * ones(3,1);
reaction_wheels_maximum_frequencies__rad_per_s = 500 * ones(3,1);

parameter_creator.addModel("Plant", RateLimitedReactionWheels(reaction_wheels_inertias__kg_m2, ...
                                                                reaction_wheels_spin_directions_B, ...
                                                                reaction_wheels_friction_coefficients__N_m_s_per_rad, ...
                                                                reaction_wheels_maximum_torques__N_m, ...
                                                                reaction_wheels_maximum_frequencies__rad_per_s));

% Actuator Models
% Magnetic Torquers
magnetic_torquers_directions = eye(3);
magnetic_torquers_max_dipole_moments__A_m2 = 5 * ones(3,1);

parameter_creator.addModel("Actuators", GenericMagneticTorquers(magnetic_torquers_directions, ...
                                                                    magnetic_torquers_max_dipole_moments__A_m2));

% GNC Algorithms Models
qfr_proportional_gain = 0; % 1E-3;
qfr_derivative_gain = 0; % 1E-1;

parameter_creator.addModel("GncAlgorithms", QuaternionFeedbackControl(qfr_proportional_gain, qfr_derivative_gain));

%% Get Parameters Structure
Parameters = parameter_creator.getParameters();

%% Add Non-Model Parameters

mass__kg = 1000; % 2;
inertia_B_B__kg_m2 = diag([166.7, 1416.7, 1416.7]); % 1*diag([1,1,1,]); % diag([16.6667, 216.6667, 216.6667]); 

Parameters.Plant.mass__kg = mass__kg;
Parameters.Plant.inertia_B_B__kg_m2 = inertia_B_B__kg_m2;

Parameters.GncAlgorithms.reaction_wheels_spin_directions_B = reaction_wheels_spin_directions_B;
Parameters.GncAlgorithms.magnetic_torquers_directions_B = magnetic_torquers_directions;
Parameters.GncAlgorithms.reaction_wheels_desaturation_gain__1_per_s = 0; % 1E-2;
Parameters.GncAlgorithms.reaction_wheels_inertias__kg_m2 = reaction_wheels_inertias__kg_m2;

%% Write Structure to Cell for Output
parameters_cells = {Parameters};
end