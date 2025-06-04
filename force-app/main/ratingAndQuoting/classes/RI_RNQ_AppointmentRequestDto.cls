/**
 * @description DTO for the appointment request.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_RNQ_AppointmentRequestDto {
	/**
	 * @description The ID of the carrier account.
	 */
	@AuraEnabled
	public String carrierAccountId { get; set; }
	/**
	 * @description The status of the appointment.
	 */
	@AuraEnabled
	public String appointmentStatus { get; set; }
	/**
	 * @description Whether to set the request.
	 */
	@AuraEnabled
	public Boolean setRequest { get; set; }
}
