---

# 🛍️ Shopify Data Unnesting Project (dbt + BigQuery)

This project transforms raw, nested Shopify JSON data into a clean, normalized Star Schema using **dbt**. It focuses on **DRY (Don't Repeat Yourself)** principles, using custom macros to handle complex BigQuery array unnesting without code duplication.

## 🏗️ Architecture Strategy

We use a **Parent-Child** data modeling strategy to handle Shopify's nested arrays (`line_items`, `shipping_lines`, `tax_lines`) while avoiding the "Fan-Out" problem (row explosion).

| Model Type | Purpose | Key Rule |
| --- | --- | --- |
| **Base Model** | Deduplicates raw data & keeps all arrays intact. | `QUALIFY row_number() = 1` (Keep latest) |
| **Staging (Parent)** | The Order Header (ID, Date, Customer). | No arrays allowed. 1 Row per Order. |
| **Staging (Children)** | Specific nested lists (Items, Shipping, Taxes). | 1 Array = 1 Table. |

---

## 🛠️ The "Secret Weapon": `l_unnest` Macro

Instead of writing repetitive `LEFT JOIN UNNEST(...)` logic, we built a macro that handles deep unnesting and automatic aliasing.

**File:** `macros/l_unnest.sql`

```sql
{% macro l_unnest(root_alias, unnest_list) %}
    {% for col_path, alias_name in unnest_list %}
        
        {# Logic: Chain the joins. Parent is either root or the previous alias. #}
        {% if loop.first %}
            {% set parent = root_alias %}
        {% else %}
            {% set parent = unnest_list[loop.index0 - 1][1] %}
        {% endif %}
        
        left join unnest({{ parent }}.{{ col_path }}) as {{ alias_name }}
    
    {% endfor %}
{% endmacro %}

```

---

## 📂 Model Breakdown

### 1. Base Model (The Source of Truth)

**File:** `models/staging/base/base_shopify__orders.sql`

* **Goal:** Read source, Deduplicate based on `updated_at`, pass arrays through.
* **Materialization:** `ephemeral` (Virtual table).

### 2. Line Items (Sales Data)

**File:** `models/staging/shopify_orders/stg_shopify__line_items.sql`

* **Grain:** One row per Product sold.
* **Unnest Depth:** Level 1 (`orders` -> `line_items`).
* **Key Validation:** `line_items.id IS NOT NULL` (Removes empty arrays).

### 3. Shipping & Discounts (Split Model A)

**File:** `models/staging/shopify_orders/stg_shopify__shipping_lines.sql`

* **Grain:** One row per Shipping Method.
* **Logic:**
* Unnests `shipping_lines`.
* Drills into `discounted_price_set` -> `presentment_money`.
* **CRITICAL FILTER:** `currency_code = orders.currency` (Prevents USD/CAD duplication).



### 4. Shipping Taxes (Split Model B)

**File:** `models/staging/shopify_orders/stg_shopify__shipping_tax_lines.sql`

* **Grain:** One row per Tax per Shipping Line.
* **Why Split?** A shipping line can have multiple taxes. Keeping them in the main table causes fan-out.
* **Test:** Unique Combination of `shipping_id` + `tax_name`.

---

## 🚨 Common Pitfalls & Fixes

### 👻 The "Ghost Row" Trap

* **Symptom:** `NULL` IDs in child tables.
* **Cause:** `LEFT JOIN UNNEST` preserves orders even if the array is empty.
* **Fix:** Always add `WHERE child_id IS NOT NULL` at the end of the model.

### 💥 The "Explosion" (Fan-Out)

* **Symptom:** `count(*)` > 1 for a primary key.
* **Cause:** Unnesting two independent lists (e.g., Taxes AND Discounts) in the same `SELECT`.
* **Fix:** Split into two separate models (Option B) or filter rigorously.

### ⏳ The "Time Travel" Error

* **Symptom:** `Unrecognized name: line_alias` in WHERE clause.
* **Cause:** Using an alias defined in `SELECT` inside the `WHERE` clause.
* **Fix:** Use the full path (`table.column`) in `WHERE`.

---