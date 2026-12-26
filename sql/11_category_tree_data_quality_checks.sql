USE ECommerceAnalysis;
GO

-- =====================================================
-- 1. CHECK MISSING VALUES AND DUPLICATE CATEGORY IDs
-- =====================================================

-- Examine the basic data quality of the CategoryTree table.

SELECT
    COUNT_BIG(*) AS total_records,

    SUM(CASE
        WHEN categoryid IS NULL
        THEN 1 ELSE 0
    END) AS missing_categoryid,

    SUM(CASE
        WHEN parentid IS NULL
        THEN 1 ELSE 0
    END) AS missing_parentid,

    COUNT(DISTINCT categoryid) AS unique_category_ids,

    (
        SELECT COUNT_BIG(*)
        FROM
        (
            SELECT categoryid
            FROM dbo.CategoryTree
            GROUP BY categoryid
            HAVING COUNT_BIG(*) > 1
        ) AS DuplicateCategories
    ) AS duplicate_category_ids

FROM dbo.CategoryTree;



-- =====================================================
-- 2. VALIDATE PARENT-CHILD RELATIONSHIPS
-- =====================================================

-- Check whether parent IDs refer to existing categories
-- and identify categories that reference themselves.

SELECT
    COUNT_BIG(*) AS total_categories,

    SUM(CASE
        WHEN ct.parentid IS NOT NULL
         AND parent.categoryid IS NULL
        THEN 1 ELSE 0
    END) AS missing_parent_references,

    SUM(CASE
        WHEN ct.categoryid = ct.parentid
        THEN 1 ELSE 0
    END) AS self_parent_relationships,

    SUM(CASE
        WHEN ct.parentid IS NULL
        THEN 1 ELSE 0
    END) AS root_categories

FROM dbo.CategoryTree AS ct

LEFT JOIN dbo.CategoryTree AS parent
    ON ct.parentid = parent.categoryid;


-- =====================================================
-- 3. CHECK FOR CIRCULAR CATEGORY RELATIONSHIPS
-- =====================================================

-- Recursively follow each category's parent hierarchy.
-- Track visited categories to detect repeated IDs.

WITH CategoryHierarchy AS
(
    -- Start from every category.
    SELECT
        categoryid AS starting_category,
        categoryid AS current_category,
        parentid,
        CAST(
            '|' + CAST(categoryid AS VARCHAR(20)) + '|'
            AS VARCHAR(MAX)
        ) AS visited_path,
        0 AS cycle_detected

    FROM dbo.CategoryTree

    UNION ALL

    -- Move from the current category to its parent.
    SELECT
        h.starting_category,
        p.categoryid,
        p.parentid,

        CAST(
            h.visited_path +
            CAST(p.categoryid AS VARCHAR(20)) + '|'
            AS VARCHAR(MAX)
        ),

        CASE
            WHEN CHARINDEX(
                '|' + CAST(p.categoryid AS VARCHAR(20)) + '|',
                h.visited_path
            ) > 0
            THEN 1
            ELSE 0
        END

    FROM CategoryHierarchy AS h

    INNER JOIN dbo.CategoryTree AS p
        ON h.parentid = p.categoryid

    WHERE h.cycle_detected = 0
)

-- Return categories whose parent hierarchy contains a cycle.
SELECT DISTINCT
    starting_category,
    visited_path AS circular_relationship_path

FROM CategoryHierarchy
WHERE cycle_detected = 1

OPTION (MAXRECURSION 32767);



-- =====================================================
-- 4. ANALYZE CATEGORY HIERARCHY DEPTH
-- =====================================================

-- Start from root categories and recursively follow
-- their child categories.

WITH CategoryHierarchy AS
(
    -- Root categories have depth 0.
    SELECT
        categoryid,
        parentid,
        0 AS hierarchy_depth
    FROM dbo.CategoryTree
    WHERE parentid IS NULL

    UNION ALL

    -- Find children of the current category.
    SELECT
        child.categoryid,
        child.parentid,
        parent.hierarchy_depth + 1
    FROM dbo.CategoryTree AS child
    INNER JOIN CategoryHierarchy AS parent
        ON child.parentid = parent.categoryid
)

-- Summarize the number of categories at each depth.
SELECT
    hierarchy_depth,
    COUNT_BIG(*) AS number_of_categories
FROM CategoryHierarchy
GROUP BY hierarchy_depth
ORDER BY hierarchy_depth

OPTION (MAXRECURSION 32767);