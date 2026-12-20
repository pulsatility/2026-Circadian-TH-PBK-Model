function new_phase_change = PHASE_MOD(phase_change)

% input of phase_change is list of phases in degrees
new_phase_change = zeros(1,length(phase_change));

for i=1:length(phase_change)
    if mod(idivide(int32(phase_change(i)), int32(180)), 2) == 0
        if phase_change(i) >= 0
            new_phase_change(i) = mod(phase_change(i), 180);
        else 
            new_phase_change(i) = -1*mod(-1*phase_change(i), 180);
        end
    else 
        if mod(phase_change(i), 180) == 0
            new_phase_change(i) = -180;
        elseif phase_change(i) >= 0
            new_phase_change(i) = -180+mod(phase_change(i), 180);
        else 
            new_phase_change(i) = mod(phase_change(i), 180);
        end
    end
end