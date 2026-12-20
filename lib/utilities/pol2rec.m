function [ans] = pol2rec(r,theta)
     ans=r*(exp(j*theta*(pi/180)));% this notation is in radians, facilitates conversion from degrees 
end