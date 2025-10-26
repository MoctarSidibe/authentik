from django.db import models
from django.contrib.auth.models import AbstractUser
from django.utils.translation import gettext_lazy as _


class User(AbstractUser):
    """
    Modèle utilisateur personnalisé avec des champs supplémentaires
    """
    email = models.EmailField(_('adresse email'), unique=True)
    phone = models.CharField(_('téléphone'), max_length=20, blank=True)
    avatar = models.ImageField(_('avatar'), upload_to='avatars/', blank=True, null=True)
    is_verified = models.BooleanField(_('vérifié'), default=False)
    created_at = models.DateTimeField(_('créé le'), auto_now_add=True)
    updated_at = models.DateTimeField(_('modifié le'), auto_now=True)
    
    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['username']
    
    class Meta:
        verbose_name = _('utilisateur')
        verbose_name_plural = _('utilisateurs')
        ordering = ['-created_at']
    
    def __str__(self):
        return self.email


class Group(models.Model):
    """
    Modèle groupe pour organiser les utilisateurs
    """
    name = models.CharField(_('nom'), max_length=100, unique=True)
    description = models.TextField(_('description'), blank=True)
    users = models.ManyToManyField(User, verbose_name=_('utilisateurs'), blank=True)
    created_at = models.DateTimeField(_('créé le'), auto_now_add=True)
    updated_at = models.DateTimeField(_('modifié le'), auto_now=True)
    
    class Meta:
        verbose_name = _('groupe')
        verbose_name_plural = _('groupes')
        ordering = ['name']
    
    def __str__(self):
        return self.name


class Permission(models.Model):
    """
    Modèle permission pour définir les droits d'accès
    """
    name = models.CharField(_('nom'), max_length=100, unique=True)
    codename = models.CharField(_('code'), max_length=100, unique=True)
    description = models.TextField(_('description'), blank=True)
    groups = models.ManyToManyField(Group, verbose_name=_('groupes'), blank=True)
    users = models.ManyToManyField(User, verbose_name=_('utilisateurs'), blank=True)
    created_at = models.DateTimeField(_('créé le'), auto_now_add=True)
    updated_at = models.DateTimeField(_('modifié le'), auto_now=True)
    
    class Meta:
        verbose_name = _('permission')
        verbose_name_plural = _('permissions')
        ordering = ['name']
    
    def __str__(self):
        return self.name


class AuditLog(models.Model):
    """
    Modèle pour tracer les actions des utilisateurs
    """
    ACTION_CHOICES = [
        ('create', _('Création')),
        ('read', _('Lecture')),
        ('update', _('Modification')),
        ('delete', _('Suppression')),
        ('login', _('Connexion')),
        ('logout', _('Déconnexion')),
    ]
    
    user = models.ForeignKey(User, on_delete=models.CASCADE, verbose_name=_('utilisateur'))
    action = models.CharField(_('action'), max_length=20, choices=ACTION_CHOICES)
    resource = models.CharField(_('ressource'), max_length=100)
    details = models.JSONField(_('détails'), default=dict, blank=True)
    ip_address = models.GenericIPAddressField(_('adresse IP'), blank=True, null=True)
    user_agent = models.TextField(_('user agent'), blank=True)
    created_at = models.DateTimeField(_('créé le'), auto_now_add=True)
    
    class Meta:
        verbose_name = _('journal d\'audit')
        verbose_name_plural = _('journaux d\'audit')
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.user.email} - {self.action} - {self.resource}"
