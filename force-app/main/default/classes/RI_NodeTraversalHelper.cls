/**
 * @description A helper class dedicated to recursively building a nested map structure from a path list.
 * @author Tridev Rai
 * @date 2025-06-24
 * @lastModifiedBy Tridev Rai
 * @lastModifiedDate 2025-08-03
 */
public class RI_NodeTraversalHelper {
    /**
     * @description A wrapper class to hold the state for the recursive node path traversal.
     */
    private class TraversalState {
        Map<String, Object> parent;
        List<String> nodePath;
        Object nodeValue;
        String currentNodeKey;
        Boolean isArrayElement;

        TraversalState(Map<String, Object> parent, List<String> nodePath, Object nodeValue) {
            this.parent = parent;
            this.nodePath = nodePath;
            this.nodeValue = nodeValue;

            String currentNodeName = nodePath[0];
            this.currentNodeKey = currentNodeName.substringBefore('[');
            this.isArrayElement = currentNodeName.contains('[');
        }
    }

    /**
     * @description Recursively builds a nested map structure from a path list (e.g., ['grandparent', 'parent', 'child']).
     *              This method serves as the entry point and orchestrator for the traversal logic.
     * @param nodePath A list of strings representing the path to the node.
     * @param nodeValue The value to set at the final node.
     * @param parentObject The initial object to build upon, can be a Map or List.
     * @return A map representing the fully constructed path.
     */
    public static Map<String, Object> traverseNodePath(List<String> nodePath, Object nodeValue, Object parentObject) {
        Map<String, Object> parent;
        if (parentObject instanceof Map<String, Object>) {
            parent = (Map<String, Object>) parentObject;
        } else if (parentObject instanceof List<Object>) {
            List<Object> parentList = (List<Object>) parentObject;
            parent = parentList.isEmpty() ? new Map<String, Object>() : (Map<String, Object>) parentList[0];
        } else {
            parent = new Map<String, Object>();
        }

        TraversalState state = new TraversalState(parent, nodePath, nodeValue);

        if (state.nodePath.size() > 1) {
            handleRecursiveStep(state);
        } else {
            setFinalNodeValue(state);
        }

        return state.parent;
    }

    /**
     * @description Handles the recursive step of the node path traversal. It finds the next node,
     *              triggers the next recursive call, and updates the parent with the result.
     * @param state The current state of the traversal.
     */
    private static void handleRecursiveStep(TraversalState state) {
        Object nextNodeObject;
        
        if (state.isArrayElement) {
            // For array elements, we need to get the specific element at the index
            String currentNodeName = state.nodePath[0];
            Integer arrayIndex = Integer.valueOf(currentNodeName.substringBetween('[', ']'));
            
            if (state.parent.containsKey(state.currentNodeKey) && 
                state.parent.get(state.currentNodeKey) instanceof List<Object>) {
                List<Object> arrayList = (List<Object>) state.parent.get(state.currentNodeKey);
                if (arrayList.size() > arrayIndex) {
                    nextNodeObject = arrayList[arrayIndex];
                } else {
                    nextNodeObject = new Map<String, Object>();
                }
            } else {
                nextNodeObject = new Map<String, Object>();
            }
        } else {
            nextNodeObject = state.parent.containsKey(state.currentNodeKey)
                ? state.parent.get(state.currentNodeKey)
                : new Map<String, Object>();
        }

        List<String> nextNodePath = new List<String>(state.nodePath);
        nextNodePath.remove(0);

        Map<String, Object> resultingNode = traverseNodePath(nextNodePath, state.nodeValue, nextNodeObject);

        if (!resultingNode.isEmpty()) {
            updateParentNode(state, resultingNode);
        }
    }

    /**
     * @description Updates the parent map with the processed child node from a recursive call.
     * @param state The current state of the traversal.
     * @param childNode The resulting node from the recursive call.
     */
    private static void updateParentNode(TraversalState state, Map<String, Object> childNode) {
        if (state.isArrayElement) {
            // Extract the array index from the original path
            String currentNodeName = state.nodePath[0];
            Integer arrayIndex = Integer.valueOf(currentNodeName.substringBetween('[', ']'));
            
            // Get existing array or create new one
            List<Object> existingArray;
            if (state.parent.containsKey(state.currentNodeKey) && 
                state.parent.get(state.currentNodeKey) instanceof List<Object>) {
                existingArray = (List<Object>) state.parent.get(state.currentNodeKey);
            } else {
                existingArray = new List<Object>();
            }
            
            // Ensure array is large enough
            while (existingArray.size() <= arrayIndex) {
                existingArray.add(new Map<String, Object>());
            }
            
            // Update the specific index
            existingArray[arrayIndex] = childNode;
            
            state.parent.put(state.currentNodeKey, existingArray);
        } else {
            state.parent.put(state.currentNodeKey, childNode);
        }
    }

    /**
     * @description Sets the final value on a node when the end of the path is reached (the base case for the recursion).
     * @param state The current state of the traversal.
     */
    private static void setFinalNodeValue(TraversalState state) {
        if (state.isArrayElement) {
            if (
                state.parent.containsKey(state.currentNodeKey) &&
                state.parent.get(state.currentNodeKey) instanceof List<Object> &&
                state.currentNodeKey != 'addresses'
            ) {
                ((List<Object>) state.parent.get(state.currentNodeKey)).add(state.nodeValue);
            } else {
                state.parent.put(state.currentNodeKey, new List<Object>{ state.nodeValue });
            }
        } else {
            state.parent.put(state.currentNodeKey, state.nodeValue);
        }
    }
}
