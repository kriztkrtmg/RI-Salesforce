import { createElement } from "lwc";
import RI_NotifyToUpdateField from "c/ri_NotifyToUpdateField";
import { getRecord } from "lightning/uiRecordApi";

describe("c-ri-notify-to-update-field", () => {
	it("Should not display a toast when the field value is false for Appointment__c", () => {
        // Arrange
        const element = createElement("c-ri-notify-to-update-field", {
            is: RI_NotifyToUpdateField
        });
        element.recordId = "001";
        element.objectApiName = "Appointment__c";
    
        // Mock getRecord wire adapter
        getRecord.emit({
            fields: {
                "Appointment__c.Show_Toast__c": { value: false }
            }
        });
    
        // Mock dispatchEvent
        const dispatchEventSpy = jest.spyOn(element, "dispatchEvent");
    
        // Act
        document.body.appendChild(element);
    
        // Assert
        expect(dispatchEventSpy).not.toHaveBeenCalled();
    });
});