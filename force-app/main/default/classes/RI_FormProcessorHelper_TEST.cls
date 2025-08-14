/**
 * @description Test class for RI_FormProcessorHelper
 * @author Tridev Rai
 * @lastModifiedBy Tridev Rai
 * @lastModifiedDate 2025-08-02
 */
@IsTest
public class RI_FormProcessorHelper_TEST {
    
    @IsTest
    static void testProcessFormQuestionWithNoExistingEntries() {
        // Create a mock question wrapper with form entries
        RI_QuestionWrapper question = new RI_QuestionWrapper();
        question.acordPath = 'addDriver';
        question.hasFormQuestions = true;
        question.formEntries = new List<List<RI_QuestionWrapper>>();
        
        // Create a form entry for a driver
        List<RI_QuestionWrapper> driverEntry = new List<RI_QuestionWrapper>();
        RI_QuestionWrapper driverNameQuestion = new RI_QuestionWrapper();
        driverNameQuestion.acordPath = 'drivers.givenName';
        driverNameQuestion.answer = 'John';
        driverNameQuestion.inputType = 'text';
        driverEntry.add(driverNameQuestion);
        
        question.formEntries.add(driverEntry);
        
        // Create empty payload
        Map<String, Object> payload = new Map<String, Object>();
        Map<String, Object> existingData = new Map<String, Object>();
        
        // Process the form question
        Test.startTest();
        RI_FormProcessorHelper.processFormQuestion(question, payload, existingData);
        Test.stopTest();
        
        // Verify that we have 1 driver
        List<Object> resultDrivers = (List<Object>) payload.get('drivers');
        
        System.assertEquals(1, resultDrivers.size(), 'Should have 1 driver when no existing entries');
        
        // Verify the driver data
        Map<String, Object> driver = (Map<String, Object>) resultDrivers[0];
        System.assertEquals('John', driver.get('givenName'), 'Driver should be John');
    }
    
    @IsTest
    static void testDriverRelationshipQuestionsScenario() {
        // This test simulates the exact scenario from the debug logs
        // where driver relationship questions are being processed
        
        // Create existing payload with 3 drivers (like existingData.json)
        Map<String, Object> existingData = new Map<String, Object>();
        List<Map<String, Object>> existingDrivers = new List<Map<String, Object>>();
        
        // First driver
        Map<String, Object> driver1 = new Map<String, Object>{
            'id' => '1',
            'occupationClass' => 'AK1',
            'licenses' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'licensedDate' => 1595979401844L,
                    'licenseState' => 'GA',
                    'licensePermitNumber' => null,
                    'licenseStatus' => 'VALID'
                }
            },
            'maritalStatus' => 'SINGLE',
            'gender' => 'MALE',
            'birthDate' => 995413001838L,
            'surname' => 'cancellation',
            'otherGivenName' => null,
            'givenName' => 'test',
            'driverType' => 'RATED'
        };
        existingDrivers.add(driver1);
        
        // Second driver
        Map<String, Object> driver2 = new Map<String, Object>{
            'id' => '2',
            'occupationClass' => 'AK5',
            'licenses' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'licensedDate' => 1278718601856L,
                    'licenseState' => 'GA',
                    'licensePermitNumber' => null,
                    'licenseStatus' => 'VALID'
                }
            },
            'maritalStatus' => 'MARRIED',
            'gender' => 'MALE',
            'birthDate' => 649381001850L,
            'surname' => 'Mishra',
            'otherGivenName' => null,
            'givenName' => 'Binod',
            'driverType' => 'RATED'
        };
        existingDrivers.add(driver2);
        
        // Third driver
        Map<String, Object> driver3 = new Map<String, Object>{
            'id' => '3',
            'occupationClass' => 'AF5',
            'licenses' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'licensedDate' => 1596065801867L,
                    'licenseState' => 'GA',
                    'licensePermitNumber' => null,
                    'licenseStatus' => 'VALID'
                }
            },
            'maritalStatus' => 'SINGLE',
            'gender' => 'FEMALE',
            'birthDate' => 965000201861L,
            'surname' => 'Maharjan',
            'otherGivenName' => null,
            'givenName' => 'Dipika',
            'driverType' => 'RATED'
        };
        existingDrivers.add(driver3);
        
        existingData.put('drivers', existingDrivers);
        
        // Create questions similar to questions.json (driver relationship questions)
        List<RI_QuestionWrapper> questions = new List<RI_QuestionWrapper>();
        
        // Driver relationship question for driver 1
        RI_QuestionWrapper question1 = new RI_QuestionWrapper();
        question1.questionId = 'SAGEPL0133';
        question1.acordPath = 'drivers[0].driverRelationshipToApplicant';
        question1.answer = 'NONRELATIVE';
        question1.inputType = 'list';
        question1.hasFormQuestions = false;
        questions.add(question1);
        
        // Driver relationship question for driver 2
        RI_QuestionWrapper question2 = new RI_QuestionWrapper();
        question2.questionId = 'SAGEPL0133';
        question2.acordPath = 'drivers[1].driverRelationshipToApplicant';
        question2.answer = 'INSURED';
        question2.inputType = 'list';
        question2.hasFormQuestions = false;
        questions.add(question2);
        
        // Driver relationship question for driver 3
        RI_QuestionWrapper question3 = new RI_QuestionWrapper();
        question3.questionId = 'SAGEPL0133';
        question3.acordPath = 'drivers[2].driverRelationshipToApplicant';
        question3.answer = 'OTHER';
        question3.inputType = 'list';
        question3.hasFormQuestions = false;
        questions.add(question3);
        
        // Process the questions
        Test.startTest();
        Map<String, Object> result = RI_PayloadBuilderHelper.buildQuoteSubmissionFromQuestions(questions, existingData);
        Test.stopTest();
        
        // Verify that we still have 3 drivers
        List<Object> resultDrivers = (List<Object>) result.get('drivers');
        System.assertEquals(3, resultDrivers.size(), 'Should preserve all 3 existing drivers');
        
        // Verify the driver relationship values were set correctly
        Map<String, Object> firstDriver = (Map<String, Object>) resultDrivers[0];
        System.assertEquals('NONRELATIVE', firstDriver.get('driverRelationshipToApplicant'), 'First driver should have NONRELATIVE relationship');
        
        Map<String, Object> secondDriver = (Map<String, Object>) resultDrivers[1];
        System.assertEquals('INSURED', secondDriver.get('driverRelationshipToApplicant'), 'Second driver should have INSURED relationship');
        
        Map<String, Object> thirdDriver = (Map<String, Object>) resultDrivers[2];
        System.assertEquals('OTHER', thirdDriver.get('driverRelationshipToApplicant'), 'Third driver should have OTHER relationship');
    }
    
    @IsTest
    static void testSimpleArrayIndexScenario() {
        // Simple test to debug array index processing
        
        // Create existing payload with 3 drivers
        Map<String, Object> existingData = new Map<String, Object>();
        List<Map<String, Object>> existingDrivers = new List<Map<String, Object>>();
        
        // First driver
        Map<String, Object> driver1 = new Map<String, Object>{
            'id' => '1',
            'givenName' => 'test',
            'surname' => 'cancellation'
        };
        existingDrivers.add(driver1);
        
        // Second driver
        Map<String, Object> driver2 = new Map<String, Object>{
            'id' => '2',
            'givenName' => 'Binod',
            'surname' => 'Mishra'
        };
        existingDrivers.add(driver2);
        
        // Third driver
        Map<String, Object> driver3 = new Map<String, Object>{
            'id' => '3',
            'givenName' => 'Dipika',
            'surname' => 'Maharjan'
        };
        existingDrivers.add(driver3);
        
        existingData.put('drivers', existingDrivers);
        
        // Create a single question to test
        List<RI_QuestionWrapper> questions = new List<RI_QuestionWrapper>();
        
        // Driver relationship question for driver 1
        RI_QuestionWrapper question1 = new RI_QuestionWrapper();
        question1.questionId = 'SAGEPL0133';
        question1.acordPath = 'drivers[0].driverRelationshipToApplicant';
        question1.answer = 'NONRELATIVE';
        question1.inputType = 'list';
        question1.hasFormQuestions = false;
        questions.add(question1);
        
        // Process the questions
        Test.startTest();
        Map<String, Object> result = RI_PayloadBuilderHelper.buildQuoteSubmissionFromQuestions(questions, existingData);
        Test.stopTest();
        
        // Verify that we still have 3 drivers
        List<Object> resultDrivers = (List<Object>) result.get('drivers');
        System.assertEquals(3, resultDrivers.size(), 'Should preserve all 3 existing drivers');
        
        // Verify the driver relationship value was set correctly
        Map<String, Object> firstDriver = (Map<String, Object>) resultDrivers[0];
        System.assertEquals('NONRELATIVE', firstDriver.get('driverRelationshipToApplicant'), 'First driver should have NONRELATIVE relationship');
        
        // Verify other drivers are unchanged
        Map<String, Object> secondDriver = (Map<String, Object>) resultDrivers[1];
        System.assertEquals('Binod', secondDriver.get('givenName'), 'Second driver should be unchanged');
        
        Map<String, Object> thirdDriver = (Map<String, Object>) resultDrivers[2];
        System.assertEquals('Dipika', thirdDriver.get('givenName'), 'Third driver should be unchanged');
    }
} 