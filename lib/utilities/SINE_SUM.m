function [amplitude, phase] = SINE_SUM(A, alpha)

% input of alpha (phase) is in degrees

x = sum(A.*cos(alpha * pi/180));
y = sum(A.*sin(alpha * pi/180));
amplitude = sqrt(x^2 + y^2);
phase = atan2(y, x) * 180/pi; % returns phase in degrees