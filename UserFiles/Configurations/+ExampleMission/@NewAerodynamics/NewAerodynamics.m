classdef NewAerodynamics < ExampleMission.DefaultConfiguration
    
        methods (Static)

                parameters_cells = configureParameters()
                
                [PlantFeedthrough, ...
                 LogPlantDynamics, ...    
                 PlantStatesDerivatives] ...
                 = plantDynamics(PlantFeedthrough, ...
                                     LogPlantDynamics, ...
                                     PlantStatesDerivatives, ...
                                     EnvironmentConditions, ...
                                     ActuatorsOutputs, ...
                                     PlantStates, ...
                                     ParametersPlant)

        end 
        
        methods (Access = public)

                [t, alpha, beta] = plotAerodynamicAngles(obj, index)

                [t, altitude__km] = plotAltitude(obj, index, earth_radius__m)

                [t, mean_altitude__km, semi_major_axis__m] = plotMeanAltitude(obj, index, earth_radius__m)

                [t, roll_torque__Nm, yaw_torque__Nm] = plotRollYawTorques(obj, index)

        end
                
end



