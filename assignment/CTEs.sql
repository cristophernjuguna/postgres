set search_path to healthcare;

--Common Table Expressions, CTEs
--1.     For each month and doctor, compute appointment counts, rank within the month, and % contribution within the doctor’s specialization.
WITH monthly_doctor_appts AS (
  SELECT
    d."DoctorID",
    d."Specialization",
    to_char(a."AppointmentDate", 'YYYY-FMMonth') AS appt_month,
    COUNT(*) AS appt_count
  FROM appointments a
  JOIN doctors d 
  ON a."DoctorID" = d."DoctorID"
  GROUP BY d."DoctorID", d."Specialization", appt_month
)
SELECT 
  "DoctorID",
  "Specialization",
  appt_month,
  appt_count,
  RANK() OVER (PARTITION BY appt_month ORDER BY appt_count DESC) AS month_rank,
  ROUND(100.0 * appt_count / SUM(appt_count) OVER (PARTITION BY appt_month, "Specialization"), 2) AS pct_within_specialization
FROM monthly_doctor_appts
ORDER BY appt_month, month_rank;


--2.     Calculate each doctor’s cancellation rate and a z-score relative to peers in the same specialization.
WITH doctor_cancellations AS (
  SELECT 
    d."DoctorID",
    d."Specialization",
    COUNT(*) FILTER (WHERE a."Status" = 'Cancelled')::float AS cancel_count,
    COUNT(*)::float AS total_appts
  FROM doctors d
  LEFT JOIN appointments a 
  ON d."DoctorID" = a."DoctorID"
  GROUP BY d."DoctorID", d."Specialization"
), 
stats AS (
  SELECT
    "Specialization",
    AVG(cancel_count / NULLIF(total_appts,0)) AS avg_rate,
    STDDEV_POP(cancel_count / NULLIF(total_appts,0)) AS stddev_rate
  FROM doctor_cancellations
  GROUP BY "Specialization"
)
SELECT 
  dc."DoctorID",
  dc."Specialization",
  (dc.cancel_count / NULLIF(dc.total_appts,0)) AS cancellation_rate,
  (dc.cancel_count / NULLIF(dc.total_appts,0) - s.avg_rate) / NULLIF(s.stddev_rate, 0) AS z_score
FROM doctor_cancellations dc
JOIN stats s 
ON dc."Specialization" = s."Specialization"
ORDER BY dc."Specialization", z_score DESC;



--3.     For every patient-day, compute a 30-day rolling sum of appointments.

WITH patient_daily AS (
    SELECT 
        "PatientID",
        DATE("AppointmentDate") AS day,
        COUNT(*) AS daily_count
    FROM appointments
    GROUP BY "PatientID", DATE("AppointmentDate")
)
SELECT 
    "PatientID",
    day,
    SUM(daily_count) OVER (
        PARTITION BY "PatientID"
        ORDER BY day
        RANGE BETWEEN INTERVAL '30 days' PRECEDING AND CURRENT ROW
    ) AS rolling_30_day_appointments
FROM patient_daily
ORDER BY "PatientID", day;



--4.     Flag admissions with a readmission within 30 days for the same patient; then report ward-level readmission rates.
WITH readmissions AS (
  SELECT 
    a1."AdmissionID",
    a1."PatientID",
    a1."WardID",
    CASE 
      WHEN EXISTS (
        SELECT 1
        FROM admissions a2
        WHERE a2."PatientID" = a1."PatientID"
          AND a2."AdmissionDate" > a1."DischargeDate"
          AND a2."AdmissionDate" <= a1."DischargeDate" + INTERVAL '30 days'
      ) THEN true
      ELSE false
    END AS has_readmission_30d
  FROM admissions a1
)
SELECT
  "WardID",
  COUNT(*) AS total_admissions,
  SUM(CASE WHEN has_readmission_30d THEN 1 ELSE 0 END) AS readmissions_30d,
  ROUND(100.0 * SUM(CASE WHEN has_readmission_30d THEN 1 ELSE 0 END) / COUNT(*), 2) AS readmission_rate_pct
FROM readmissions
GROUP BY "WardID"
ORDER BY readmission_rate_pct DESC;

--5.     For each admission, compute days to the first payment; then report the median days-to-first-payment per patient.
WITH first_payments AS (
  SELECT
    adm."AdmissionID",
    adm."PatientID",
    MIN(p."PaymentDate") AS first_payment_date,
    adm."AdmissionDate"
  FROM admissions adm
  LEFT JOIN bills b
  ON adm."AdmissionID" = b."AdmissionID"
  LEFT JOIN payments p 
  ON b."BillID" = p."BillID"
  GROUP BY adm."AdmissionID", adm."PatientID", adm."AdmissionDate"
), admission_days_to_payment AS (
  SELECT 
    "AdmissionID",
    "PatientID",
    CASE 
      WHEN first_payment_date IS NOT NULL THEN (first_payment_date::date - "AdmissionDate"::date)
      ELSE NULL
    END AS days_to_first_payment
  FROM first_payments
)
SELECT
  "PatientID",
  PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_to_first_payment) AS median_days_to_first_payment
FROM admission_days_to_payment
WHERE days_to_first_payment IS NOT NULL
GROUP BY "PatientID";
