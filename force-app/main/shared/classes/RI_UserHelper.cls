/**
 * @description Helper class for user operations.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_UserHelper {
    /**
     * @description Gets a user by their ID.
     * @param userId The ID of the user.
     * @return User The user.
     */
    public static User getUserById(String userId) {
        List<User> users = RI_UserSelector.getUserById((Id) userId);
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    /**
     * @description Gets a user by their username.
     * @param username The username of the user.
     * @return User The user.
     */
    public static User getUserByUsername(String username) {
        List<User> users = RI_UserSelector.getUserByUsername(username);
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    /**
     * @description Gets a user by their email address.
     * @param email The email address of the user.
     * @return User The user.
     */
    public static User getUserByEmailAddress(String email) {
        List<User> users = RI_UserSelector.getUserByEmailAddress(email);
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    /**
     * @description Gets a user by their mobile phone number.
     * @param formattedSMS The mobile phone number of the user.
     * @return User The user.
     */
    public static User getUserByMobilePhone(String formattedSMS) {
        List<User> users = RI_UserSelector.getUserByMobilePhone(formattedSMS);
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    /**
     * @description Gets the current user's role from Salesforce.
     * @return String The user's role name or a default role.
     */
    public static String getUserRole() {
        try {
            User currentUser = [
                SELECT Id, UserRole.Name, Profile.Name
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            // Return the user role name if available, otherwise use profile name
            if (currentUser.UserRole != null && String.isNotBlank(currentUser.UserRole.Name)) {
                return currentUser.UserRole.Name;
            } else if (String.isNotBlank(currentUser.Profile.Name)) {
                return currentUser.Profile.Name;
            } else {
                return 'User'; // Default fallback
            }
        } catch (Exception e) {
            System.debug('Error getting user role: ' + e.getMessage());
            return 'User'; // Default fallback
        }
    }

    /**
     * @description Exception class for user helper.
     */
    public class UserHelperException extends Exception {
    }
}
