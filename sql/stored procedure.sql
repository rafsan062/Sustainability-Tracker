-- Extra: Stored Procedure for calculating total carbon emission by a user.
DELIMITER |
CREATE PROCEDURE CalculateTotalEmission(
    IN inputUserID INT UNSIGNED,
    OUT totalCarbonEmission DECIMAL(10, 2)
)
BEGIN
    SELECT 
        (SELECT IFNULL(SUM(E.CarbonEmission), 0) 
		FROM ElectricityUsage E 
		WHERE E.UserID = inputUserID) 
        +
        (SELECT IFNULL(SUM(T.CarbonEmission), 0) 
		FROM Transportation T 
		WHERE T.UserID = inputUserID) 
        +
        (SELECT IFNULL(SUM(WU.CarbonEmission), 0) 
		FROM WaterUsage WU 
		WHERE WU.UserID = inputUserID)
        +
        (SELECT IFNULL(SUM(WG.CarbonEmission), 0) 
        FROM WasteGeneration WG 
        WHERE WG.UserID = inputUserID)
    INTO totalCarbonEmission;
END;
|
DELIMITER ;


