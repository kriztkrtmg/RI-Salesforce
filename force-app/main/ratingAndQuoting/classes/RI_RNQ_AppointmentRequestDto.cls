public class RI_RNQ_AppointmentRequestDto {
	@AuraEnabled
	public String carrierAccountId { get; set; }

	@AuraEnabled
	public String appointmentStatus { get; set; }

	@AuraEnabled
	public Boolean setAppointment { get; set; }
}
