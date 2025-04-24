/**
 * @description       : RI_TruckCoverage holds the data related to Coverage Details
 * @owner             : Sushant Babu Luitel
 * @last modified on  : 04-23-2025
 * @last modified by  : Sushant Babu Luitel
**/
@SuppressWarnings('PMD.OneDeclarationPerLine')
@isTest
public with sharing class RI_TruckCoverage {
    public Integer radiusOfOperation, motorTruckCargoLimit, trailerInterchangeLimit, nonOwnedTrailerLimit, generalLiabilityCoverage;
    public String commoditiesHauled;
    public Boolean unlimitedCoverage;
}