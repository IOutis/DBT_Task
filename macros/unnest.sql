{% macro l_unnest(root_alias, unnest_list) %}

    {% for col_path, alias_name in unnest_list %}
        
        {% if loop.first %}
            {% set parent = root_alias %}
        {% else %}
            {% set parent = unnest_list[loop.index0 - 1][1] %}
        {% endif %}
        
        left join unnest({{ parent }}.{{ col_path }}) as {{ alias_name }}
    
    {% endfor %}

{% endmacro %}