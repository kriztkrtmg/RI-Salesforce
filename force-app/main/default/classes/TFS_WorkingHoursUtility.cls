/**
 * @description       : Utility class for working hours adjustments and time calculations.
 * @author            : Prakash
 * @group             : SLA  Working Hours Utility
 * @last modified on  : 13-08-2025
 * @last modified by  : Prakash
 **/

public with sharing class TFS_WorkingHoursUtility {
    
    /**
     * @description Adjust start time to working hours
     * @param startTime Original start time
     * @return DateTime Adjusted start time within working hours
     */
    public static DateTime adjustToWorkingHours(DateTime startTime) {
        DateTime workStart = DateTime.newInstance(startTime.date(), Time.newInstance(9, 0, 0, 0));
        DateTime workEnd = DateTime.newInstance(startTime.date(), Time.newInstance(17, 0, 0, 0));

        if (startTime < workStart) {
            return workStart;
        }
        if (startTime >= workEnd) {
            Date nextDay = RI_Utils.getNextWorkingDay(startTime.date()).date();
            return DateTime.newInstance(nextDay, Time.newInstance(9, 0, 0, 0));
        }
        return startTime;
    }

    /**
     * @description Calculate SLA for 5PM tasks
     * @param startTime Start time for calculation
     * @return DateTime SLA due date
     */
    public static DateTime calculateFivePMSLA(DateTime startTime) {
        DateTime threePM = DateTime.newInstance(startTime.date(), Time.newInstance(15, 0, 0, 0));

        if (startTime < threePM) {
            return DateTime.newInstance(startTime.date(), Time.newInstance(17, 0, 0, 0));
        }

        Date nextDay = RI_Utils.getNextWorkingDay(startTime.date()).date();
        return DateTime.newInstance(nextDay, Time.newInstance(17, 0, 0, 0));
    }

    /**
     * @description Calculate SLA for standard tasks
     * @param startTime Start time for calculation
     * @param slaHours Number of SLA hours
     * @return DateTime SLA due date
     */
    public static DateTime calculateStandardSLA(DateTime startTime, Decimal slaHours) {
        Long remainingMinutes = Math.round(slaHours * 60);
        DateTime currentTime = startTime;

        while (remainingMinutes > 0) {
            Integer minutesLeft = (17 * 60) - (currentTime.hour() * 60 + currentTime.minute());

            if (minutesLeft >= remainingMinutes) {
                currentTime = currentTime.addMinutes(remainingMinutes.intValue());
                remainingMinutes = 0;
            } else {
                remainingMinutes -= minutesLeft;
                Date nextDay = RI_Utils.getNextWorkingDay(currentTime.date()).date();
                currentTime = DateTime.newInstance(nextDay, Time.newInstance(9, 0, 0, 0));
            }
        }

        if (RI_Utils.isWeekend(currentTime.date())) {
            currentTime = DateTime.newInstance(
                RI_Utils.getNextWorkingDay(currentTime.date()).date(),
                currentTime.time()
            );
        }

        return currentTime;
    }

    /**
     * @description Calculate Activity Date for 5PM tasks based on 3PM cutoff
     * @param startTime Start time for calculation (already adjusted to working hours)
     * @return Date Activity Date for 5PM tasks
     */
    public static Date calculateActivityDate(DateTime startTime) {
        DateTime threePM = DateTime.newInstance(startTime.date(), Time.newInstance(15, 0, 0, 0));

        if (startTime < threePM) {
            return startTime.date();
        }

        Date nextWorkingDay = RI_Utils.getNextWorkingDay(startTime.date()).date();
        return nextWorkingDay;
    }
} 