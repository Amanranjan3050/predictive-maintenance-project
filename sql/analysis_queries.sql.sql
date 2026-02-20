CREATE DATABASE predictivemaintenance;

SELECT * FROM predictivemaintenance.market_pipe_thickness_loss_dataset;
-- RENAME THE TABLE
alter table predictivemaintenance.market_pipe_thickness_loss_dataset rename to predictive_maintenance;
select * from predictive_maintenance;
use predictivemaintenance;

select * from predictive_maintenance;
-- 1-> Calculate the corrosion rate feature engineering -- 
select material, grade, Round((thickness_loss_mm/time_years),2) as corrosion_rate from predictive_maintenance;

-- 2-> Calculate Minimum allowable thickness --
-- 3-> Calculate Remaining life.
	-- 	Remaining Life=(current thickness-allowable thickness)/corrosion rate--  
-- Minimum Thickness (t) = p*d/(2*s*e) + (p*y) 

-- P = Design pressure (in psi)
-- D = Outside diameter (mm)
-- S = Allowable stress (depends on material, in psi)
-- E = Weld joint efficiency (typically 0.85 to 1.0)
-- Y = Temperature coefficient (typically ~0.4)
-- E = 0.85 (weld joint efficiency)
-- Y = 0.4 (temperature coefficient)
-- Convert the metrics from mm to inch--  

 --     Allowable Stress= Maximum_pressure/safety factor(n)
 --  Minimum allowable thickness 
with cte as (
select *,  round((Max_pressure_psi/1.5),2) as allowable_stress from predictive_maintenance) 

select ,round(((Max_pressure_psi*Pipe_size_mm)/((2 allowable_stress)+Max_pressure_psi*0.4)),2) as Min_Thickness from cte ;


-- Remaining Life 
select *, round(((Thickness_mm+Thickness_Loss_mm) - Min_Thickness)/(thickness_loss_mm/time_years*25.4),2) as Remaining_life
 from (
 with cte as (
select *,  round((Max_pressure_psi/1.5),2) as allowable_stress from predictive_maintenance)

select ,round(((Max_pressure_psi*Pipe_size_mm/25.4)/((2 allowable_stress)+Max_pressure_psi*0.4)),2) as Min_Thickness from cte)a;

--  4 -> Calculate the material Loss Percent -- 

--   Material Loss % = (Thickness Loss*100/Initial Thickness)-- 
 select *, round((Thickness_Loss_mm*100/Thickness_mm),2) as Material_loss_percent from predictive_maintenance;
 
 -- 5->  find the material which has maximum strength? -- 
with cte as
 (
 select material, round((Max_Pressure_psi/1.5),2) as tensile_strength from predictive_maintenance
)
 select material, tensile_strength from cte where tensile_strength in (select max(tensile_strength) from cte);
 
 -- 6-> how many materials have high tensile strength?
with cte as
 (
 select material, round((Max_Pressure_psi/1.5),2) as tensile_strength from predictive_maintenance
)
 select count(material) as cnt from cte where tensile_strength in (select max(tensile_strength) from cte);

-- 7-> Find the material which has maximum life?
select material, max(((Thickness_mm+Thickness_Loss_mm) - Min_Thickness)/(thickness_loss_mm/time_years*25.4)) as Remaining_life
 from (
 with cte as (
select *,  round((Max_pressure_psi/1.5),2) as allowable_stress from predictive_maintenance)

select ,round(((Max_pressure_psi*Pipe_size_mm/25.4)/((2 allowable_stress)+Max_pressure_psi*0.4)),2) as Min_Thickness from cte)a
group by material 
order by remaining_life desc
limit 1;


-- 8-> Find the material which has high corrosion rate?
with cte as 
( select material,  (thickness_loss_mm/time_years) as corrosion_rate from predictive_maintenance
) 
select material from cte where corrosion_rate in (select max(corrosion_rate) from cte)
;

-- 9-> calculate how to select material based on temperature --
select material, Grade, 
	case 
    when Temperature_C < 0 then "Cold_Place"
	when Temperature_C < 50 then "Normal_Places"
    else "Hot Places"
	end as material_places
from predictive_maintenance;

-- 10-> Which pipelines are projected to fall below minimum thickness in the next 3 years?

select material,Grade, Thickness_mm, time_years from (
with cte as (

select *,  round((Max_pressure_psi/1.5),2) as allowable_stress from predictive_maintenance)

select ,round(((Max_pressure_psi*Pipe_size_mm/25.4)/((2 allowable_stress)+Max_pressure_psi*0.4)),2) as Min_Thickness from cte )a 
where Thickness_mm < min_thickness and time_years <= 3;

-- 11->  Which materials show the highest thickness loss at elevated temperatures?

select material, Temperature_c, max(thickness_loss_mm) as max_thickness_loss from predictive_maintenance
where temperature_c in (select max(Temperature_C) from predictive_maintenance)
group by Material, Temperature_C;
 
 -- 12->  Material replacement recommondation based on remaining life?
 with remaining_life_data as (
select *, round(((Thickness_mm+Thickness_Loss_mm) - Min_Thickness)/(thickness_loss_mm/time_years*25.4),2) as Remaining_life
 from (
 with cte as (
select *,  round((Max_pressure_psi/1.5),2) as allowable_stress from predictive_maintenance)

select ,round(((Max_pressure_psi*Pipe_size_mm/25.4)/((2 allowable_stress)+Max_pressure_psi*0.4)),2) as Min_Thickness from cte)a
)
select material, Grade,
	case
		when remaining_life < 1 then "Replacement required"
        when remaining_life >= 1 then "No Replace required"
	end as pipe_replacement from remaining_life_data;