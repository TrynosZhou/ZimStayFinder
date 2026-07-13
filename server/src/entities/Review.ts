import { Entity, PrimaryColumn, Column, CreateDateColumn } from 'typeorm';

@Entity('reviews')
export class Review {
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  listingId!: string;

  @Column('uuid')
  tenantId!: string;

  @Column({ default: '' })
  tenantName!: string;

  @Column({ type: 'int' })
  rating!: number;

  @Column({ type: 'text', default: '' })
  feedback!: string;

  @CreateDateColumn()
  timestamp!: Date;
}

@Entity('saved_filters')
export class SavedFilter {
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  tenantId!: string;

  @Column()
  name!: string;

  @Column({ default: 'Zimbabwe' })
  country!: string;

  @Column({ default: 'All' })
  town!: string;

  @Column({ type: 'decimal', precision: 12, scale: 2, nullable: true })
  maxPrice!: number | null;

  @Column({ default: false })
  emailNotificationsEnabled!: boolean;

  @Column({ default: true })
  pushNotificationsEnabled!: boolean;
}

@Entity('inquiries')
export class Inquiry {
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  tenantId!: string;

  @Column('uuid')
  listingId!: string;

  @Column({ default: '' })
  listingTitle!: string;

  @Column({ default: '' })
  agentName!: string;

  @Column({ default: '' })
  agentEmail!: string;

  @Column({ type: 'text', default: '' })
  message!: string;

  @CreateDateColumn()
  timestamp!: Date;
}

@Entity('chat_messages')
export class ChatMessage {
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  listingId!: string;

  @Column('uuid')
  senderId!: string;

  @Column({ default: '' })
  senderName!: string;

  @Column({ type: 'text' })
  message!: string;

  @Column({ default: false })
  isFromOwner!: boolean;

  @CreateDateColumn()
  timestamp!: Date;
}

@Entity('notifications')
export class PropertyNotification {
  @PrimaryColumn('uuid')
  id!: string;

  @Column('uuid')
  tenantId!: string;

  @Column({ default: '' })
  title!: string;

  @Column({ type: 'text', default: '' })
  message!: string;

  @Column({ default: '' })
  propertyId!: string;

  @Column({ default: false })
  isRead!: boolean;

  @CreateDateColumn()
  timestamp!: Date;
}

@Entity('favorites')
export class Favorite {
  @PrimaryColumn('uuid')
  tenantId!: string;

  @PrimaryColumn('uuid')
  listingId!: string;
}
