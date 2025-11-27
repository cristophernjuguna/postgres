set search_path to healthcare;

--Functions
--1. Combine patients’ first and last names into a single FullName column. 
SELECT "PatientID",
       CONCAT("FirstName", ' ', "LastName") AS FullName
FROM patients;

--2. Return doctor names in UPPERCASE and their specialization in lowercase. 
select "DoctorID",
upper(concat("FirstName", ' ', "LastName")) as doc_name,
lower("Specialization") as specialization
from doctors;

--3. List patients whose first-name length > 6 and also show the first 3 characters of their first name. 
SELECT "PatientID",
       "FirstName",
       LENGTH("FirstName") AS FirstNameLength,
       SUBSTRING("FirstName" FROM 1 FOR 3) AS First3Chars
FROM patients
WHERE LENGTH("FirstName") > 6;


--4. For each appointment, display the year and the month extracted from AppointmentDate. 
SELECT "AppointmentID",
       EXTRACT(YEAR FROM "AppointmentDate") AS Year,
       EXTRACT(MONTH FROM "AppointmentDate") AS Month
FROM appointments;

--5. Calculate each patient’s age in years from DateOfBirth. 
SELECT "PatientID",
       "FirstName",
       "LastName",
       DATE_PART('year', AGE(current_date, "DateOfBirth")) AS AgeYears
FROM patients;

--6. Find the average TotalAmount from Bills, rounded to 2 decimals. 
SELECT ROUND(AVG("TotalAmount")::numeric, 2) AS AvgTotalAmount
FROM bills;


--7. Replace NULL DischargeDate values with the text “Still Admitted” for admissions. 
SELECT "AdmissionID",
       "PatientID",
       "AdmissionDate",
       COALESCE(TO_CHAR("DischargeDate", 'YYYY-MM-DD'), 'Still Admitted') AS DischargeStatus
FROM admissions;

--8. Categorize each bill as Low, Medium, or High based on TotalAmount using CASE. 
select "BillID", "TotalAmount",
case
when "TotalAmount" < 1000 then 'Low'
when "TotalAmount" between 1000 and 5000 then 'Medium'
else 'High'
end as BillCategory
from bills;


--9. For each doctor, compute total billed amount from related bills and return only those above the overall average (use GROUP BY + HAVING).
SELECT d."DoctorID",
       d."FirstName",
       d."LastName",
       SUM(b."TotalAmount") AS TotalBilled
FROM doctors d
JOIN appointments a 
ON d."DoctorID" = a."DoctorID"
JOIN bills b 
ON a."AppointmentID" IN (
  SELECT "AppointmentID" 
  FROM appointments 
  WHERE "DoctorID" = d."DoctorID"
)
GROUP BY d."DoctorID", d."FirstName", d."LastName"
HAVING SUM(b."TotalAmount") > (
  SELECT AVG(doctor_total) FROM (
    SELECT SUM(b2."TotalAmount") AS doctor_total
    FROM doctors d2
    JOIN appointments a2 on
    d2."DoctorID" = a2."DoctorID"
    JOIN bills b2 
    ON a2."AppointmentID" = b2."AdmissionID" OR a2."AppointmentID" = b2."BillID"
    GROUP BY d2."DoctorID"
  ) sub
);


--10. Rank each patient’s appointments by the number of prescriptions they have (use a window function like RANK).
WITH presc_counts AS (
  SELECT a."AppointmentID", a."PatientID", COUNT(pres."PrescriptionID") AS PrescCount
  FROM appointments a
  LEFT JOIN prescriptions pres
  ON a."AppointmentID" = pres."AppointmentID"
  GROUP BY a."AppointmentID", a."PatientID"
)
SELECT "AppointmentID", "PatientID", PrescCount,
       RANK() OVER (PARTITION BY "PatientID" ORDER BY PrescCount DESC) AS AppointmentRank
FROM presc_counts
ORDER BY "PatientID", AppointmentRank;

