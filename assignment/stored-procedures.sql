set search_path to healthcare;

--stored-procedures:
--1.     Write a procedure hospital.add_patient(...) that inserts a new row into Patients given patient_id, first_name, last_name, gender, date_of_birth, email, phone.
create or replace procedure healthcare.add_patients(in P_PatientID text, in P_FirstName text, in P_LastName text,
in P_Gender text, in P_DateOfBirth date, in P_Email text, in P_PhoneNumber text)
LANGUAGE plpgsql AS $$
begin
	insert into healthcare.patients("PatientID", "FirstName", "LastName", "Gender","DateOfBirth","Email", "PhoneNumber")
	values(P_PatientId, P_FirstName, P_LastName, P_Gender, P_DateOfBirth, P_Email, P_PhoneNumber);
end;
$$;

--2.     Create a procedure hospital.update_appointment_status(p_appointment_id, p_status, INOUT p_updated int) that sets an appointment’s Status and returns how many rows were updated.

CREATE OR REPLACE PROCEDURE healthcare.update_appointment_status( p_appointment_id INT,  p_status VARCHAR,  INOUT p_updated INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE healthcare.appointments
  SET Status = p_status
  WHERE AppointmentID = p_appointment_id;
  
  GET DIAGNOSTICS p_updated = ROW_COUNT;
END;
$$;


--3.     Write a procedure hospital.delete_old_appointments(p_patient_id, p_before_date, INOUT p_deleted int) that deletes that patient’s appointments before a given date and returns the number deleted.

CREATE OR REPLACE PROCEDURE healthcare.delete_old_appointments(p_patient_id VARCHAR, p_before_date DATE, INOUT p_deleted INT)
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM healthcare.appointments
  WHERE PatientID = p_patient_id AND AppointmentDate < p_before_date;

  GET DIAGNOSTICS p_deleted = ROW_COUNT;
END;
$$;


--4.     Create a procedure hospital.settle_bill(p_bill_id) that marks a bill as settled by setting PaidAmount = TotalAmount and OutstandingAmount = 0. If the bill is already settled, raise an error.
CREATE OR REPLACE PROCEDURE healthcare.settle_bill(
  p_bill_id INT
)
LANGUAGE plpgsql AS $$
DECLARE
  current_outstanding NUMERIC;
BEGIN
  SELECT OutstandingAmount INTO current_outstanding
  FROM healthcare.bills
  WHERE BillsID = p_bill_id;

  IF current_outstanding IS NULL THEN
    RAISE EXCEPTION 'Bill ID % not found', p_bill_id;
  ELSIF current_outstanding <= 0 THEN
    RAISE EXCEPTION 'Bill ID % is already settled', p_bill_id;
  ELSE
    UPDATE healthcare.bills
    SET PaidAmount = TotalAmount,
        OutstandingAmount = 0
    WHERE BillsID = p_bill_id;
  END IF;
END;
$$;


--5. Write a procedure hospital.add_appointment(p_appointment_id, p_patient_id, p_doctor_id, p_datetime, p_status default 'Scheduled', p_nurse_id default null) that inserts a new row into Appointments using the provided values
CREATE OR REPLACE PROCEDURE healthcare.add_appointment(
  p_appointment_id INT,
  p_patient_id VARCHAR,
  p_doctor_id VARCHAR,
  p_datetime TIMESTAMP,
  p_status VARCHAR DEFAULT 'Scheduled',
  p_nurse_id VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO healthcare.appointments (
    AppointmentID, PatientID, DoctorID, AppointmentDate, Status, NurseID
  ) VALUES (
    p_appointment_id, p_patient_id, p_doctor_id, p_datetime, p_status, p_nurse_id
  );
END;
$$;
