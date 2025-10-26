from django.contrib import admin
from django.utils.translation import gettext_lazy as _
from .models import Group


@admin.register(Group)
class GroupAdmin(admin.ModelAdmin):
    list_display = ['name', 'description', 'user_count', 'created_at']
    list_filter = ['created_at']
    search_fields = ['name', 'description']
    readonly_fields = ['created_at', 'updated_at']
    filter_horizontal = ['users']
    
    def user_count(self, obj):
        return obj.users.count()
    user_count.short_description = _('nombre d\'utilisateurs')
